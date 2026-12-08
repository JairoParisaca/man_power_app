import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/tokens/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/status_label.dart';
import '../../domain/vacaciones.dart';

/// Etiqueta de estado de una solicitud.
class EstadoSolicitudLabel extends StatelessWidget {
  const EstadoSolicitudLabel({
    super.key,
    required this.estado,
    this.iconSize = 18,
  });

  final EstadoSolicitud estado;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final kais = context.kais;
    final (label, icon, color) = switch (estado) {
      EstadoSolicitud.aprobada => (
        'Aprobada',
        Icons.check_circle_outline_rounded,
        kais.onTime,
      ),
      EstadoSolicitud.pendiente => (
        'Pendiente',
        Icons.schedule_rounded,
        context.colors.secondary,
      ),
      EstadoSolicitud.rechazada => (
        'Rechazada',
        Icons.block_rounded,
        kais.late,
      ),
      EstadoSolicitud.cancelada => (
        'Cancelada',
        Icons.cancel_outlined,
        kais.late,
      ),
    };
    return StatusLabel(
      label: label,
      icon: icon,
      color: color,
      iconSize: iconSize,
    );
  }
}

/// Contenido de una fila de solicitud: fechas, detalle y estado.
class SolicitudResumen extends StatelessWidget {
  const SolicitudResumen({
    super.key,
    required this.solicitud,
    this.folioPrimero = false,
  });

  final SolicitudVacaciones solicitud;

  /// En Inicio el texto es "Solicitud #VAC-189 · 1 día descontado";
  /// en Vacaciones "1 día descontado · #VAC-189".
  final bool folioPrimero;

  @override
  Widget build(BuildContext context) {
    final variant = context.colors.onSurfaceVariant;
    final dias = solicitud.diasHabiles
        ? '${Fmt.days(solicitud.dias)} hábiles'
        : '${Fmt.days(solicitud.dias)} ${solicitud.dias == 1 ? 'descontado' : 'descontados'}';
    final folio = TextSpan(
      text: solicitud.folioVisible,
      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
    );

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                Fmt.dateRange(solicitud.inicio, solicitud.fin),
                style: context.text.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text.rich(
                folioPrimero
                    ? TextSpan(
                        text: 'Solicitud ',
                        children: [
                          folio,
                          TextSpan(text: ' · $dias'),
                        ],
                      )
                    : TextSpan(text: '$dias · ', children: [folio]),
                style: context.text.bodyMedium?.copyWith(color: variant),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        EstadoSolicitudLabel(
          estado: solicitud.estado,
          iconSize: folioPrimero ? 16 : 18,
        ),
      ],
    );
  }
}
