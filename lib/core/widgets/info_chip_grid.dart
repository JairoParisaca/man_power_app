import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import '../theme/tokens/app_spacing.dart';

/// Dato con ícono para [InfoChipGrid].
@immutable
class InfoChip {
  const InfoChip({
    required this.icon,
    required this.label,
    required this.value,
    this.mono = false,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;

  /// Valor en tipografía monoespaciada (horas, minutos, folios).
  final bool mono;
  final Color? valueColor;
}

/// Rejilla de 2 columnas de datos con ícono, etiqueta y valor. Reemplaza
/// listas largas de filas "etiqueta … valor".
class InfoChipGrid extends StatelessWidget {
  const InfoChipGrid({super.key, required this.chips});

  final List<InfoChip> chips;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    Widget chip(InfoChip c) => Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: AppRadius.lgAll,
      ),
      child: Row(
        children: [
          Icon(c.icon, size: 18, color: colors.primary),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // La etiqueta se achica antes que cortarse ("Entrada ·
                // Esp. 07:30" en teléfonos angostos).
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    c.label,
                    maxLines: 1,
                    style: context.text.labelSmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(
                  c.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: c.mono
                      ? context.mono(c.valueColor ?? colors.onSurface)
                      : context.text.labelMedium?.copyWith(
                          color: c.valueColor ?? colors.onSurface,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return Column(
      children: [
        for (var i = 0; i < chips.length; i += 2) ...[
          if (i > 0) const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(child: chip(chips[i])),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: i + 1 < chips.length
                    ? chip(chips[i + 1])
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
