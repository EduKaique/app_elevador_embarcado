import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Retorna os prefixos /24 (`a.b.c`) das redes IPv4 do aparelho.
typedef RedesLocais = Future<List<String>> Function();

Future<List<String>> redesLocaisDoAparelho() async {
  final interfaces = await NetworkInterface.list(
    type: InternetAddressType.IPv4,
  );
  final prefixos = <String>{};
  for (final i in interfaces) {
    for (final a in i.addresses) {
      if (a.isLoopback || a.isLinkLocal) continue;
      final p = a.address.split('.');
      if (p.length == 4) prefixos.add('${p[0]}.${p[1]}.${p[2]}');
    }
  }
  return prefixos.toList();
}

/// Procura o ESP32 varrendo as redes /24 do celular (porta 80).
class DescobertaElevador {
  DescobertaElevador({http.Client? client, RedesLocais? redesLocais})
    : _client = client ?? http.Client(),
      _redesLocais = redesLocais ?? redesLocaisDoAparelho;

  static const tamanhoLote = 50;

  final http.Client _client;
  final RedesLocais _redesLocais;

  /// `true` só para 200 com JSON que tenha `versao` e `estado`.
  Future<bool> responde(
    String host, {
    Duration timeout = const Duration(milliseconds: 400),
  }) async {
    try {
      final resp = await _client
          .get(Uri.http(host, '/estado'))
          .timeout(timeout);
      if (resp.statusCode != 200) return false;
      final corpo = jsonDecode(utf8.decode(resp.bodyBytes));
      return corpo is Map &&
          corpo.containsKey('versao') &&
          corpo.containsKey('estado');
    } catch (_) {
      return false;
    }
  }

  /// Primeiro IP que responder, ou `null`.
  Future<String?> procurar() async {
    for (final rede in await _redesLocais()) {
      for (var ini = 1; ini <= 254; ini += tamanhoLote) {
        final fim = ini + tamanhoLote > 255 ? 255 : ini + tamanhoLote;
        final hosts = [for (var n = ini; n < fim; n++) '$rede.$n'];
        final achou = await Future.wait(hosts.map(responde));
        final i = achou.indexOf(true);
        if (i >= 0) return hosts[i];
      }
    }
    return null;
  }

  void close() => _client.close();
}
