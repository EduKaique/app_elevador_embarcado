import 'package:app_elevador_embarcado/data/estado_elevador.dart';
import 'package:app_elevador_embarcado/data/resultado_chamada.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EstadoElevador.fromJson', () {
    test('parado: andar preenchido, destino null', () {
      final e = EstadoElevador.fromJson({
        'versao': 3,
        'estado': 'parado',
        'andar': 1,
        'destino': null,
        'acionadoPor': 'app',
        'mensagem': 'Chegou',
      });
      expect(e.versao, 3);
      expect(e.estado, MovimentoElevador.parado);
      expect(e.andar, 1);
      expect(e.destino, isNull);
      expect(e.acionadoPor, OrigemAcionamento.app);
      expect(e.mensagem, 'Chegou');
    });

    test('subindo: andar null, destino 2, origem botao', () {
      final e = EstadoElevador.fromJson({
        'versao': 7,
        'estado': 'subindo',
        'andar': null,
        'destino': 2,
        'acionadoPor': 'botao',
        'mensagem': 'Botao: chamada aceita',
      });
      expect(e.estado, MovimentoElevador.subindo);
      expect(e.andar, isNull);
      expect(e.destino, 2);
      expect(e.acionadoPor, OrigemAcionamento.botao);
    });

    test('descendo: destino 1', () {
      final e = EstadoElevador.fromJson({
        'versao': 8,
        'estado': 'descendo',
        'andar': null,
        'destino': 1,
        'acionadoPor': 'app',
        'mensagem': '',
      });
      expect(e.estado, MovimentoElevador.descendo);
      expect(e.destino, 1);
    });

    test('campos ausentes/null não quebram', () {
      final e = EstadoElevador.fromJson({'estado': 'parado'});
      expect(e.andar, isNull);
      expect(e.destino, isNull);
      expect(e.mensagem, '');
      expect(e.acionadoPor, OrigemAcionamento.desconhecida);
    });
  });

  group('ResultadoChamada.fromJson', () {
    const estado = {
      'versao': 1,
      'estado': 'subindo',
      'andar': null,
      'destino': 2,
      'acionadoPor': 'app',
      'mensagem': 'ok',
    };

    test('aceita', () {
      final r = ResultadoChamada.fromJson({
        'resultado': 'aceita',
        'aceita': true,
        'estadoAtual': estado,
      });
      expect(r.resultado, TipoResultado.aceita);
      expect(r.aceita, isTrue);
      expect(r.estadoAtual?.destino, 2);
    });

    test('ja_no_andar, recusada_ocupado e recusada_invalida', () {
      expect(
        ResultadoChamada.fromJson({'resultado': 'ja_no_andar', 'aceita': false})
            .resultado,
        TipoResultado.jaNoAndar,
      );
      expect(
        ResultadoChamada.fromJson({
          'resultado': 'recusada_ocupado',
          'aceita': false,
          'estadoAtual': estado,
        }).resultado,
        TipoResultado.recusadaOcupado,
      );
      final inv = ResultadoChamada.fromJson({
        'resultado': 'recusada_invalida',
        'aceita': false,
      });
      expect(inv.resultado, TipoResultado.recusadaInvalida);
      expect(inv.estadoAtual, isNull);
    });
  });
}
