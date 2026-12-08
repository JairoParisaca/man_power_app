import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/tokens/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../domain/vacaciones.dart';

/// Ícono y color de cada estado de solicitud.
(IconData, Color) estiloEstadoSolicitud(
  BuildContext context,
  EstadoSolicitud estado,
) => switch (estado) {
  EstadoSolicitud.aprobada => (
    Icons.check_circle_outline_rounded,
    context.kais.onTime,
  ),
  EstadoSolicitud.pendiente => (Icons.schedule_rounded, context.kais.warning),
  EstadoSolicitud.rechazada => (Icons.block_rounded, context.kais.late),
  EstadoSolicitud.anulada => (Icons.cancel_outlined, context.kais.late),
  EstadoSolicitud.reprogramada => (
    Icons.event_repeat_rounded,
    context.colors.onSurfaceVariant,
  ),
};

/// Etiqueta de estado de una solicitud.
class EstadoSolicitudLabel extends StatelessWidget {
  const EstadoSolicitudLabel({
    super.key,
    required this.estado,
    this.iconSize = 18,
    this.mayusculas = false,
  });

  final EstadoSolicitud estado;
  final double iconSize;

  /// `PENDIENTE` en vez de `Pendiente` (detalle).
  final bool mayusculas;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = estiloEstadoSolicitud(context, estado);
    return StatusLabel(
      label: mayusculas ? estado.codigo : estado.etiqueta,
      icon: icon,
      color: color,
      iconSize: iconSize,
    );
  }
}

/// Texto secundario: `1.5 días · VA · #25` / `1 día descontado · #18`.
String detalleSolicitud(SolicitudVacaciones s, {bool folioPrimero = false}) {
  final dias = switch (s.estado) {
    EstadoSolicitud.aprobada when s.descuentaSaldo =>
      '${Fmt.dias(s.cantidadDias)} ${s.cantidadDias == 1 ? 'descontado' : 'descontados'}',
    EstadoSolicitud.pendiente =>
      '${Fmt.dias(s.cantidadDias)} · ${s.tipoVacacionCodigo}',
    _ => Fmt.dias(s.cantidadDias),
  };
  return folioPrimero
      ? 'Solicitud ${s.folioVisible} · $dias'
      : '$dias · ${s.folioVisible}';
}

/// Contenido de una fila de solicitud: fechas, detalle y estado.
class SolicitudResumen extends StatelessWidget {
  const SolicitudResumen({
    super.key,
    required this.solicitud,
    this.folioPrimero = false,
  });

  final SolicitudVacaciones solicitud;
  final bool folioPrimero;

  @override
  Widget build(BuildContext context) {
    final variant = context.colors.onSurfaceVariant;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                Fmt.dateRange(solicitud.fechaDesde, solicitud.fechaHasta),
                style: context.text.titleMedium,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                detalleSolicitud(solicitud, folioPrimero: folioPrimero),
                style: context.text.bodyMedium?.copyWith(
                  color: variant,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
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
