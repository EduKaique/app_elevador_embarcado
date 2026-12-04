import 'package:equatable/equatable.dart';

import 'estado_elevador.dart';

enum TipoResultado { aceita, jaNoAndar, recusadaOcupado, recusadaInvalida }

class ResultadoChamada extends Equatable {
  const ResultadoChamada({
    required this.resultado,
    required this.aceita,
    required this.estadoAtual,
  });

  final TipoResultado resultado;
  final bool aceita;
  final EstadoElevador? estadoAtual;

  factory ResultadoChamada.fromJson(Map<String, dynamic> json) {
    final estado = json['estadoAtual'];
    return ResultadoChamada(
      resultado: switch (json['resultado']) {
        'aceita' => TipoResultado.aceita,
        'ja_no_andar' => TipoResultado.jaNoAndar,
        'recusada_ocupado' => TipoResultado.recusadaOcupado,
        _ => TipoResultado.recusadaInvalida,
      },
      aceita: json['aceita'] == true,
      estadoAtual: estado is Map<String, dynamic>
          ? EstadoElevador.fromJson(estado)
          : null,
    );
  }

  @override
  List<Object?> get props => [resultado, aceita, estadoAtual];
}
