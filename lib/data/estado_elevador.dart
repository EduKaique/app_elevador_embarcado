import 'package:equatable/equatable.dart';

enum MovimentoElevador { parado, subindo, descendo }

enum OrigemAcionamento { app, botao, desconhecida }

class EstadoElevador extends Equatable {
  const EstadoElevador({
    required this.versao,
    required this.estado,
    required this.andar,
    required this.destino,
    required this.acionadoPor,
    required this.mensagem,
  });

  final int versao;
  final MovimentoElevador estado;

  final int? andar;

  final int? destino;
  final OrigemAcionamento acionadoPor;
  final String mensagem;

  factory EstadoElevador.fromJson(Map<String, dynamic> json) {
    return EstadoElevador(
      versao: (json['versao'] as num?)?.toInt() ?? 0,
      estado: switch (json['estado']) {
        'subindo' => MovimentoElevador.subindo,
        'descendo' => MovimentoElevador.descendo,
        _ => MovimentoElevador.parado,
      },
      andar: (json['andar'] as num?)?.toInt(),
      destino: (json['destino'] as num?)?.toInt(),
      acionadoPor: switch (json['acionadoPor']) {
        'app' => OrigemAcionamento.app,
        'botao' => OrigemAcionamento.botao,
        _ => OrigemAcionamento.desconhecida,
      },
      mensagem: (json['mensagem'] as String?) ?? '',
    );
  }

  @override
  List<Object?> get props => [
    versao,
    estado,
    andar,
    destino,
    acionadoPor,
    mensagem,
  ];
}
