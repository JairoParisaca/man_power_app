import 'package:flutter/material.dart';

import '../../../../core/widgets/status_label.dart';
import '../../../../shared/presentation/tono_estado_style.dart';
import '../../domain/asistencia.dart';

/// Etiqueta de estado de una jornada ("A tiempo", "Retardo", "Sin calcular").
class EstadoAsistenciaLabel extends StatelessWidget {
  const EstadoAsistenciaLabel({
    super.key,
    required this.dia,
    this.iconSize = 18,
  });

  final DiaAsistencia dia;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final tono = dia.estado.tono;
    return StatusLabel(
      label: dia.etiquetaEstado,
      icon: tono.icon,
      color: tono.color(context),
      iconSize: iconSize,
    );
  }
}
