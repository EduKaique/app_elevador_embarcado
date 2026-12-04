import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/elevador_api.dart';
import '../data/resultado_chamada.dart';
import 'elevador_state.dart';

class ElevadorCubit extends Cubit<ElevadorState> {
  ElevadorCubit(
    this._api, {
    this.intervalo = const Duration(milliseconds: 500),
    this.falhasParaDesconectar = 2,
  }) : super(const ElevadorState());

  final ElevadorApi _api;
  final Duration intervalo;
  final int falhasParaDesconectar;

  Timer? _timer;
  bool _pausado = true;
  int _falhas = 0;
  int _avisoId = 0;

  void iniciar() {
    if (isClosed || !_pausado) return;
    _pausado = false;
    _timer?.cancel();
    _timer = Timer(Duration.zero, _consultar);
  }

  void pausar() {
    _pausado = true;
    _timer?.cancel();
    _timer = null;
  }

  void retomar() => iniciar();

  Future<void> _consultar() async {
    if (isClosed || _pausado) return;
    try {
      final estado = await _api.buscarEstado();
      if (isClosed) return;
      _falhas = 0;
      emit(state.copyWith(conexao: Conexao.conectado, estado: estado));
    } on ElevadorApiException {
      if (isClosed) return;
      _falhas++;
      if (_falhas >= falhasParaDesconectar &&
          state.conexao != Conexao.desconectado) {
        emit(state.copyWith(conexao: Conexao.desconectado));
      }
    }
    if (isClosed || _pausado) return;
    _timer = Timer(intervalo, _consultar);
  }

  Future<void> chamar(int andar) async {
    if (!state.podeChamar) return;
    emit(state.copyWith(enviando: true));
    try {
      final r = await _api.chamar(andar);
      if (isClosed) return;
      emit(
        state.copyWith(
          enviando: false,
          estado: r.estadoAtual,
          aviso: _avisoDe(r, andar),
        ),
      );
    } on ElevadorApiException {
      if (isClosed) return;
      emit(
        state.copyWith(
          enviando: false,
          aviso: _novoAviso(
            'Sem resposta do elevador; verifique o estado',
            TipoAviso.erro,
          ),
        ),
      );
    }
  }

  Aviso _avisoDe(ResultadoChamada r, int andar) {
    return switch (r.resultado) {
      TipoResultado.aceita => _novoAviso(
        'Chamada aceita: elevador indo para o $andarº andar',
        TipoAviso.sucesso,
      ),
      TipoResultado.jaNoAndar => _novoAviso(
        'O elevador já está no $andarº andar',
        TipoAviso.informativo,
      ),
      TipoResultado.recusadaOcupado => _novoAviso(
        'Recusada: elevador ocupado em deslocamento',
        TipoAviso.erro,
      ),
      TipoResultado.recusadaInvalida => _novoAviso(
        'Recusada: andar inválido',
        TipoAviso.erro,
      ),
    };
  }

  Aviso _novoAviso(String msg, TipoAviso tipo) => Aviso(++_avisoId, msg, tipo);

  @override
  Future<void> close() {
    _pausado = true;
    _timer?.cancel();
    _api.close();
    return super.close();
  }
}
