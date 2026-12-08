import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/tokens/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/widgets.dart';
import '../../../../shared/presentation/tono_estado_style.dart';
import '../../domain/asistencia.dart';

/// Abre el detalle completo de una jornada.
Future<void> showDetalleJornadaSheet(BuildContext context, DiaAsistencia dia) =>
    showAppBottomSheet<void>(
      context,
      builder: (_) => DetalleJornadaSheet(dia: dia),
    );

/// Detalle de una jornada: horario, minutos, tramos y observaciones.
class DetalleJornadaSheet extends StatelessWidget {
  const DetalleJornadaSheet({super.key, required this.dia});

  final DiaAsistencia dia;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final variant = colors.onSurfaceVariant;
    final tono = dia.estado.tono;

    String min(int? m) => m == null ? '—' : Fmt.minutes(m);
    String hora(TimeOfDay? t) => t == null ? '—' : Fmt.time(t);
    String instante(DateTime? d) => d == null ? '—' : Fmt.clock(d);

    Widget fila(String etiqueta, String valor, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              etiqueta,
              style: context.text.bodyMedium?.copyWith(color: variant),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Text(valor, style: context.mono(color ?? colors.onSurface)),
        ],
      ),
    );

    return BottomSheetLayout(
      title: Fmt.longDay(dia.fecha),
      subtitle: Text(
        '${dia.horarioNombre ?? 'Sin horario asignado'} · '
        '${Fmt.date(dia.fecha)}',
        style: context.text.labelMedium?.copyWith(color: variant),
      ),
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                min(dia.minutosTrabajados),
                style: context.text.displayMedium?.copyWith(
                  color: colors.primary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            StatusLabel(
              label: dia.etiquetaEstado,
              icon: tono.icon,
              color: tono.color(context),
            ),
          ],
        ),
        const CaptionText('Tiempo trabajado'),
        const SizedBox(height: AppSpacing.lg),
        GroupedList(
          header: 'Horario',
          children: [
            fila('Entrada esperada', hora(dia.entradaEsperada)),
            fila('Salida esperada', hora(dia.salidaEsperada)),
            fila('Entrada registrada (BO)', instante(dia.entradaRegistrada)),
            fila('Salida registrada (BO)', instante(dia.salidaRegistrada)),
            fila(
              'Marcaciones',
              dia.cantidadMarcaciones == null
                  ? '—'
                  : '${dia.cantidadMarcaciones}',
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        GroupedList(
          header: 'Minutos',
          children: [
            fila('Exigibles', min(dia.minutosExigibles)),
            fila(
              'Atraso',
              min(dia.minutosAtraso),
              color: (dia.minutosAtraso ?? 0) > 0 ? colors.error : null,
            ),
            fila(
              'Salida anticipada',
              min(dia.minutosSalidaAnticipada),
              color: (dia.minutosSalidaAnticipada ?? 0) > 0
                  ? colors.error
                  : null,
            ),
            fila('Justificados', min(dia.minutosJustificados)),
          ],
        ),
        if (dia.tramos.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          GroupedList(
            header: 'Tramos (${dia.tramos.length})',
            children: [
              for (final t in dia.tramos)
                Padding(
                  padding: AppSpacing.groupedRow,
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${t.numero}. ${t.nombre}',
                              style: context.text.titleMedium,
                            ),
                            Text(
                              'Esperado ${Fmt.timeRange(t.inicioEsperado, t.finEsperado, sep: '–')} · '
                              'Registrado ${Fmt.time(t.entradaRegistrada)}–${Fmt.time(t.salidaRegistrada)}',
                              style: context.text.labelMedium?.copyWith(
                                color: variant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            Text(
                              '${Fmt.minutes(t.minutosTrabajados)} de ${Fmt.minutes(t.minutosEsperados)}'
                              '${t.minutosAtraso > 0 ? ' · ${t.minutosAtraso} min atraso' : ''}'
                              '${t.minutosSalidaAnticipada > 0 ? ' · ${t.minutosSalidaAnticipada} min antes' : ''}',
                              style: context.text.labelMedium?.copyWith(
                                color: variant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      StatusLabel(
                        label: t.estado == EstadoTramo.desconocido
                            ? '—'
                            : t.estado.etiqueta,
                        icon: t.estado.tono.icon,
                        color: t.estado.tono.color(context),
                        iconSize: 16,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
        if (dia.observaciones.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.lg),
          GroupedList(
            header: 'Observaciones',
            children: [
              for (final o in dia.observaciones)
                Padding(
                  padding: AppSpacing.groupedRow,
                  child: Text(o, style: context.text.bodyMedium),
                ),
            ],
          ),
        ],
        if (dia.estado == EstadoAsistencia.sinCalcular) ...[
          const SizedBox(height: AppSpacing.lg),
          const CaptionText(
            'Esta jornada aún no tiene cálculo diario; no se considera ausencia.',
          ),
        ],
      ],
    );
  }
}
