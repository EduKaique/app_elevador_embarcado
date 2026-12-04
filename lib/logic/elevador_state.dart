import 'package:equatable/equatable.dart';

import '../data/estado_elevador.dart';

enum Conexao { conectando, conectado, desconectado }

enum TipoAviso { sucesso, informativo, erro }

class Aviso extends Equatable {
  const Aviso(this.id, this.mensagem, this.tipo);
  final int id;
  final String mensagem;
  final TipoAviso tipo;

  @override
  List<Object?> get props => [id, mensagem, tipo];
}

class ElevadorState extends Equatable {
  const ElevadorState({
    this.conexao = Conexao.conectando,
    this.estado,
    this.enviando = false,
    this.aviso,
  });

  final Conexao conexao;

  final EstadoElevador? estado;

  final bool enviando;
  final Aviso? aviso;

  bool get podeChamar => conexao == Conexao.conectado && !enviando;

  ElevadorState copyWith({
    Conexao? conexao,
    EstadoElevador? estado,
    bool? enviando,
    Aviso? aviso,
  }) {
    return ElevadorState(
      conexao: conexao ?? this.conexao,
      estado: estado ?? this.estado,
      enviando: enviando ?? this.enviando,
      aviso: aviso ?? this.aviso,
    );
  }

  @override
  List<Object?> get props => [conexao, estado, enviando, aviso];
}
