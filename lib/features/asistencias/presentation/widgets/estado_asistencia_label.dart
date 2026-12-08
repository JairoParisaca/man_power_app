import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/widgets/status_label.dart';
import '../../domain/asistencia.dart';

/// Etiqueta de estado de un día de asistencia.
class EstadoAsistenciaLabel extends StatelessWidget {
  const EstadoAsistenciaLabel({super.key, required this.estado});

  final EstadoAsistencia estado;

  @override
  Widget build(BuildContext context) {
    final kais = context.kais;
    return switch (estado) {
      EstadoAsistencia.aTiempo => StatusLabel(
        label: 'A tiempo',
        icon: Icons.check_circle_outline_rounded,
        color: kais.onTime,
      ),
      EstadoAsistencia.retardo => StatusLabel(
        label: 'Retardo',
        icon: Icons.schedule_rounded,
        color: kais.late,
      ),
      EstadoAsistencia.falta => StatusLabel(
        label: 'Falta',
        icon: Icons.cancel_outlined,
        color: kais.late,
      ),
    };
  }
}
