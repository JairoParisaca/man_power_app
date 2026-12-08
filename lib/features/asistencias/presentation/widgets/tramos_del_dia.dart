import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/tokens/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/asistencia.dart';

/// Marcas registradas por tramo ("Mañana ent. 08:10 · Mañana sal. 12:00 …"),
/// en filas de 4 columnas. La entrada con atraso y la salida anticipada se
/// resaltan en color de error.
class TramosDelDia extends StatelessWidget {
  const TramosDelDia({super.key, required this.tramos});

  final List<TramoJornada> tramos;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final celdas = <(String, TimeOfDay?, bool)>[
      for (final t in tramos) ...[
        ('${t.nombre} ent.', t.entradaRegistrada, t.minutosAtraso > 0),
        ('${t.nombre} sal.', t.salidaRegistrada, t.minutosSalidaAnticipada > 0),
      ],
    ];

    Widget celda((String, TimeOfDay?, bool) c) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          c.$1,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: context.text.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
        Text(
          Fmt.time(c.$2),
          style: context.mono(c.$3 ? colors.error : colors.onSurface),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < celdas.length; i += 4) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = i; j < i + 4; j++) ...[
                if (j > i) const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: j < celdas.length
                      ? celda(celdas[j])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

/// Resumen en una línea: `07:28–12:02 · 13:00–16:34`.
String rangoTramos(List<TramoJornada> tramos) => tramos
    .map(
      (t) => '${Fmt.time(t.entradaRegistrada)}–${Fmt.time(t.salidaRegistrada)}',
    )
    .join(' · ');
