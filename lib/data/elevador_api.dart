import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'estado_elevador.dart';
import 'resultado_chamada.dart';

class ElevadorApiException implements Exception {
  const ElevadorApiException(this.mensagem);
  final String mensagem;

  @override
  String toString() => 'ElevadorApiException: $mensagem';
}

class ElevadorApi {
  ElevadorApi({
    required this.host,
    http.Client? client,
    this.timeout = const Duration(seconds: 2),
  }) : client = client ?? http.Client();

  final String host;
  final http.Client client;
  final Duration timeout;

  Future<EstadoElevador> buscarEstado() async {
    final resp = await _enviar(() => client.get(Uri.http(host, '/estado')));
    if (resp.statusCode != 200) {
      throw ElevadorApiException('HTTP ${resp.statusCode}');
    }
    return EstadoElevador.fromJson(_json(resp));
  }

  Future<ResultadoChamada> chamar(int andar) async {
    final resp = await _enviar(
      () => client.post(Uri.http(host, '/chamar', {'andar': '$andar'})),
    );
    if (resp.statusCode != 200 &&
        resp.statusCode != 409 &&
        resp.statusCode != 400) {
      throw ElevadorApiException('HTTP ${resp.statusCode}');
    }
    return ResultadoChamada.fromJson(_json(resp));
  }

  Future<http.Response> _enviar(Future<http.Response> Function() req) async {
    try {
      return await req().timeout(timeout);
    } on TimeoutException {
      throw const ElevadorApiException('timeout');
    } on http.ClientException catch (e) {
      throw ElevadorApiException(e.message);
    } catch (e) {
      throw ElevadorApiException('$e');
    }
  }

  Map<String, dynamic> _json(http.Response resp) {
    try {
      final corpo = jsonDecode(utf8.decode(resp.bodyBytes));
      if (corpo is Map<String, dynamic>) return corpo;
    } on FormatException {
      // cai no throw abaixo
    }
    throw const ElevadorApiException('resposta inválida');
  }

  void close() => client.close();
}
