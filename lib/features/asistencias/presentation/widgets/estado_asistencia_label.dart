import 'package:flutter/material.dart';

import '../../../../core/widgets/status_label.dart';
import '../../../../shared/presentation/tono_estado_style.dart';
import '../../domain/asistencia.dart';

/// Ícono propio de cada estado de jornada (cae al del tono si no tiene).
IconData iconoEstadoAsistencia(EstadoAsistencia e) => switch (e) {
  EstadoAsistencia.enCurso => Icons.pending_outlined,
  EstadoAsistencia.completa ||
  EstadoAsistencia.regularizada => Icons.check_circle_outline_rounded,
  EstadoAsistencia.conAtraso => Icons.schedule_rounded,
  EstadoAsistencia.salidaAnticipada => Icons.logout_rounded,
  EstadoAsistencia.marcacionIncompleta ||
  EstadoAsistencia.conIncidencias ||
  EstadoAsistencia.parcialmenteJustificada => Icons.warning_amber_rounded,
  EstadoAsistencia.ausencia => Icons.event_busy_rounded,
  EstadoAsistencia.vacacion => Icons.beach_access_outlined,
  EstadoAsistencia.feriado => Icons.celebration_outlined,
  EstadoAsistencia.diaLibre => Icons.weekend_outlined,
  _ => e.tono.icon,
};

/// Etiqueta de estado de una jornada ("A tiempo", "Retardo", "Día libre").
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
    return StatusLabel(
      label: dia.etiquetaEstado,
      icon: iconoEstadoAsistencia(dia.estado),
      color: dia.estado.tono.color(context),
      iconSize: iconSize,
    );
  }
}
