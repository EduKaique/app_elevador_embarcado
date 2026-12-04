import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/descoberta_elevador.dart';

enum EstadoDescoberta { ociosa, procurando, naoEncontrada }

class DescobertaCubit extends Cubit<EstadoDescoberta> {
  DescobertaCubit(this._descoberta) : super(EstadoDescoberta.ociosa);

  final DescobertaElevador _descoberta;

  /// Varre a rede. Retorna o IP encontrado ou `null`.
  Future<String?> procurar() async {
    if (state == EstadoDescoberta.procurando) return null;
    emit(EstadoDescoberta.procurando);
    final ip = await _descoberta.procurar();
    if (isClosed) return ip;
    emit(ip == null ? EstadoDescoberta.naoEncontrada : EstadoDescoberta.ociosa);
    return ip;
  }

  /// Teste rápido do IP salvo (pode ser `IP:porta`, por isso timeout maior).
  Future<bool> responde(String host) =>
      _descoberta.responde(host, timeout: const Duration(seconds: 2));

  @override
  Future<void> close() {
    _descoberta.close();
    return super.close();
  }
}
