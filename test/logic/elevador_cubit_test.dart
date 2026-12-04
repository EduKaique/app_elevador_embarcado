import 'dart:async';

import 'package:app_elevador_embarcado/data/elevador_api.dart';
import 'package:app_elevador_embarcado/data/estado_elevador.dart';
import 'package:app_elevador_embarcado/data/resultado_chamada.dart';
import 'package:app_elevador_embarcado/logic/elevador_cubit.dart';
import 'package:app_elevador_embarcado/logic/elevador_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockApi extends Mock implements ElevadorApi {}

const parado1 = EstadoElevador(
  versao: 1,
  estado: MovimentoElevador.parado,
  andar: 1,
  destino: null,
  acionadoPor: OrigemAcionamento.app,
  mensagem: 'pronto',
);
const subindo = EstadoElevador(
  versao: 2,
  estado: MovimentoElevador.subindo,
  andar: null,
  destino: 2,
  acionadoPor: OrigemAcionamento.app,
  mensagem: 'indo',
);

ResultadoChamada resultado(TipoResultado t, EstadoElevador e) =>
    ResultadoChamada(
      resultado: t,
      aceita: t == TipoResultado.aceita,
      estadoAtual: e,
    );

void main() {
  late MockApi api;
  late ElevadorCubit cubit;
  const intervalo = Duration(milliseconds: 10);

  setUp(() {
    api = MockApi();
    when(() => api.close()).thenReturn(null);
    when(() => api.buscarEstado()).thenAnswer((_) async => parado1);
    cubit = ElevadorCubit(api, intervalo: intervalo);
  });

  tearDown(() => cubit.close());

  Future<void> esperarConectado() async {
    cubit.iniciar();
    await cubit.stream.firstWhere((s) => s.conexao == Conexao.conectado);
  }

  test('primeira resposta conecta e mostra o estado do ESP', () async {
    await esperarConectado();
    expect(cubit.state.estado, parado1);
    expect(cubit.state.podeChamar, isTrue);
  });

  test('chamada aceita: usa estadoAtual da resposta e avisa', () async {
    when(() => api.chamar(2))
        .thenAnswer((_) async => resultado(TipoResultado.aceita, subindo));
    await esperarConectado();
    await cubit.chamar(2);
    expect(cubit.state.estado, subindo);
    expect(cubit.state.aviso?.tipo, TipoAviso.sucesso);
    expect(cubit.state.enviando, isFalse);
    verify(() => api.chamar(2)).called(1);
  });

  test('recusada por ocupado', () async {
    when(() => api.chamar(1)).thenAnswer(
      (_) async => resultado(TipoResultado.recusadaOcupado, subindo),
    );
    await esperarConectado();
    await cubit.chamar(1);
    expect(cubit.state.aviso?.mensagem, contains('ocupado'));
    expect(cubit.state.aviso?.tipo, TipoAviso.erro);
  });

  test('já no andar', () async {
    when(() => api.chamar(1))
        .thenAnswer((_) async => resultado(TipoResultado.jaNoAndar, parado1));
    await esperarConectado();
    await cubit.chamar(1);
    expect(cubit.state.aviso?.mensagem, contains('já está'));
    expect(cubit.state.aviso?.tipo, TipoAviso.informativo);
  });

  test('recusada inválida', () async {
    when(() => api.chamar(1)).thenAnswer(
      (_) async => resultado(TipoResultado.recusadaInvalida, parado1),
    );
    await esperarConectado();
    await cubit.chamar(1);
    expect(cubit.state.aviso?.mensagem, contains('inválido'));
  });

  test('botões ficam desabilitados durante o POST', () async {
    final c = Completer<ResultadoChamada>();
    when(() => api.chamar(2)).thenAnswer((_) => c.future);
    await esperarConectado();
    final f = cubit.chamar(2);
    expect(cubit.state.enviando, isTrue);
    expect(cubit.state.podeChamar, isFalse);
    c.complete(resultado(TipoResultado.aceita, subindo));
    await f;
    expect(cubit.state.podeChamar, isTrue);
  });

  test('POST com timeout: avisa e não repete', () async {
    when(() => api.chamar(2)).thenThrow(const ElevadorApiException('timeout'));
    await esperarConectado();
    await cubit.chamar(2);
    expect(
      cubit.state.aviso?.mensagem,
      'Sem resposta do elevador; verifique o estado',
    );
    await Future<void>.delayed(const Duration(milliseconds: 80));
    verify(() => api.chamar(2)).called(1);
  });

  test('desconecta após 2 falhas seguidas, não antes', () async {
    await esperarConectado();
    var chamadas = 0;
    when(() => api.buscarEstado()).thenAnswer((_) async {
      chamadas++;
      throw const ElevadorApiException('timeout');
    });
    await cubit.stream.firstWhere((s) => s.conexao == Conexao.desconectado);
    expect(chamadas, greaterThanOrEqualTo(2));
    expect(cubit.state.podeChamar, isFalse);
    // Com os botões desabilitados, chamar() não envia nada.
    await cubit.chamar(2);
    verifyNever(() => api.chamar(any()));
  });

  test('reconecta na primeira resposta sem reenviar POST', () async {
    await esperarConectado();
    when(() => api.buscarEstado())
        .thenAnswer((_) async => throw const ElevadorApiException('x'));
    await cubit.stream.firstWhere((s) => s.conexao == Conexao.desconectado);
    when(() => api.buscarEstado()).thenAnswer((_) async => subindo);
    await cubit.stream.firstWhere((s) => s.conexao == Conexao.conectado);
    expect(cubit.state.estado, subindo);
    verifyNever(() => api.chamar(any()));
  });

  test('polling sem requisições sobrepostas', () async {
    var emVoo = 0;
    var maximo = 0;
    when(() => api.buscarEstado()).thenAnswer((_) async {
      emVoo++;
      if (emVoo > maximo) maximo = emVoo;
      await Future<void>.delayed(const Duration(milliseconds: 40));
      emVoo--;
      return parado1;
    });
    cubit.iniciar();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    expect(maximo, 1);
  });

  test('pausar para o polling e close fecha o client', () async {
    await esperarConectado();
    cubit.pausar();
    await Future<void>.delayed(const Duration(milliseconds: 40));
    clearInteractions(api);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    verifyNever(() => api.buscarEstado());
    await cubit.close();
    verify(() => api.close()).called(1);
  });
}
