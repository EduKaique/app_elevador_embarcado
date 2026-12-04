// Simulador do ESP32 do elevador (Dart puro).
//
// Uso: dart run tool/fake_esp32.dart [porta]      (padrão 8080)
// No terminal: digite 1 ou 2 + Enter para simular os botões físicos.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

const _deslocamento = Duration(seconds: 2);

int _versao = 1;
String _estado = 'parado'; // parado | subindo | descendo
int _andar = 1;
int? _destino;
String _acionadoPor = 'app';
String _mensagem = 'Elevador pronto';

Map<String, dynamic> _json() => {
  'versao': _versao,
  'estado': _estado,
  'andar': _estado == 'parado' ? _andar : null,
  'destino': _estado == 'parado' ? null : _destino,
  'acionadoPor': _acionadoPor,
  'mensagem': _mensagem,
};

void _mudou(String mensagem) {
  _versao++;
  _mensagem = mensagem;
  stdout.writeln(
    '[v$_versao] $_estado andar=$_andar destino=$_destino - $mensagem',
  );
}

/// Retorna 'aceita', 'ja_no_andar', 'recusada_ocupado' ou 'recusada_invalida'.
String _chamar(int? andar, String origem) {
  final prefixo = origem == 'botao' ? 'Botao' : 'App';
  if (andar != 1 && andar != 2) return 'recusada_invalida';
  if (_estado != 'parado') {
    if (origem == 'botao') _mensagem = 'Botao: ocupado';
    return 'recusada_ocupado';
  }
  if (andar == _andar) return 'ja_no_andar';

  _estado = andar! > _andar ? 'subindo' : 'descendo';
  _destino = andar;
  _acionadoPor = origem;
  _mudou('$prefixo: chamada aceita');
  Timer(_deslocamento, () {
    _estado = 'parado';
    _andar = andar;
    _destino = null;
    _mudou('Chegou ao $andarº andar');
  });
  return 'aceita';
}

Future<void> _responder(
  HttpResponse resp,
  int status,
  Map<String, dynamic> corpo,
) async {
  resp
    ..statusCode = status
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(corpo));
  await resp.close();
}

Future<void> _tratar(HttpRequest req) async {
  final resp = req.response;
  final caminho = req.uri.path;
  if (req.method == 'GET' && caminho == '/estado') {
    return _responder(resp, 200, _json());
  }
  if (req.method == 'POST' && caminho == '/chamar') {
    final andar = int.tryParse(req.uri.queryParameters['andar'] ?? '');
    final resultado = _chamar(andar, 'app');
    final status = switch (resultado) {
      'recusada_ocupado' => 409,
      'recusada_invalida' => 400,
      _ => 200,
    };
    return _responder(resp, status, {
      'resultado': resultado,
      'aceita': resultado == 'aceita',
      'estadoAtual': _json(),
    });
  }
  return _responder(resp, 404, {'erro': 'nao encontrado'});
}

Future<void> main(List<String> args) async {
  final porta = args.isNotEmpty ? int.parse(args.first) : 8080;
  final server = await HttpServer.bind(InternetAddress.anyIPv4, porta);
  stdout.writeln('ESP32 falso em http://0.0.0.0:$porta');
  stdout.writeln('Digite 1 ou 2 + Enter para simular os botoes fisicos.');

  stdin.transform(utf8.decoder).transform(const LineSplitter()).listen((l) {
    final n = int.tryParse(l.trim());
    if (n == null) return;
    final r = _chamar(n, 'botao');
    if (r != 'aceita') stdout.writeln('Botao $n: $r');
  });

  await for (final req in server) {
    unawaited(_tratar(req));
  }
}
