import 'dart:convert';

import 'package:app_elevador_embarcado/data/descoberta_elevador.dart';
import 'package:app_elevador_embarcado/logic/descoberta_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const _ok = '{"versao":1,"estado":"parado","andar":1}';

DescobertaElevador _descoberta(
  Future<http.Response> Function(http.Request) handler, {
  List<String> redes = const ['192.168.43'],
}) => DescobertaElevador(
  client: MockClient(handler),
  redesLocais: () async => redes,
);

void main() {
  test('acha o IP que responde com JSON válido', () async {
    final d = _descoberta(
      (r) async => r.url.host == '192.168.43.77'
          ? http.Response(_ok, 200)
          : throw http.ClientException('sem rota'),
    );
    expect(await d.procurar(), '192.168.43.77');
  });

  test('rejeita 404, JSON sem versao/estado e corpo inválido', () async {
    for (final resp in [
      http.Response(_ok, 404),
      http.Response('{"foo":1}', 200),
      http.Response('{"versao":1}', 200),
      http.Response('nao e json', 200),
    ]) {
      expect(await _descoberta((_) async => resp).responde('1.2.3.4'), isFalse);
    }
    expect(
      await _descoberta((_) async => http.Response(_ok, 200))
          .responde('1.2.3.4'),
      isTrue,
    );
  });

  test('nada encontrado retorna null e testa os 254 hosts', () async {
    final vistos = <String>{};
    final d = _descoberta((r) async {
      vistos.add(r.url.host);
      return http.Response('x', 404);
    });
    expect(await d.procurar(), isNull);
    expect(vistos.length, 254);
    expect(vistos, containsAll(['192.168.43.1', '192.168.43.254']));
  });

  test('no máximo 50 requisições simultâneas', () async {
    var emVoo = 0;
    var maximo = 0;
    final d = _descoberta((r) async {
      emVoo++;
      if (emVoo > maximo) maximo = emVoo;
      await Future<void>.delayed(const Duration(milliseconds: 1));
      emVoo--;
      return http.Response('x', 404);
    });
    await d.procurar();
    expect(maximo, 50);
  });

  test('varre várias redes', () async {
    final d = _descoberta(
      (r) async => r.url.host == '10.0.0.5'
          ? http.Response(jsonEncode({'versao': 2, 'estado': 'subindo'}), 200)
          : http.Response('x', 404),
      redes: ['192.168.1', '10.0.0'],
    );
    expect(await d.procurar(), '10.0.0.5');
  });

  group('DescobertaCubit', () {
    test('achou: procurando -> ociosa', () async {
      final cubit = DescobertaCubit(
        _descoberta(
          (r) async => r.url.host.endsWith('.9')
              ? http.Response(_ok, 200)
              : http.Response('x', 404),
        ),
      );
      final estados = <EstadoDescoberta>[];
      cubit.stream.listen(estados.add);
      expect(await cubit.procurar(), '192.168.43.9');
      await Future<void>.delayed(Duration.zero);
      expect(estados, [EstadoDescoberta.procurando, EstadoDescoberta.ociosa]);
      await cubit.close();
    });

    test('não achou: procurando -> naoEncontrada', () async {
      final cubit = DescobertaCubit(
        _descoberta((_) async => http.Response('x', 404)),
      );
      final estados = <EstadoDescoberta>[];
      cubit.stream.listen(estados.add);
      expect(await cubit.procurar(), isNull);
      await Future<void>.delayed(Duration.zero);
      expect(estados, [
        EstadoDescoberta.procurando,
        EstadoDescoberta.naoEncontrada,
      ]);
      await cubit.close();
    });
  });
}
