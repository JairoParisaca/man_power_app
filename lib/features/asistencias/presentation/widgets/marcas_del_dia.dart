import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/tokens/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/asistencia.dart';

/// Tira de 4 columnas con las marcas del día (Ent. mañ, Sal. alm, ...).
class MarcasDelDia extends StatelessWidget {
  const MarcasDelDia({
    super.key,
    required this.marcas,
    this.marcasConRetardo = const {},
  });

  final Map<TipoMarca, TimeOfDay?> marcas;
  final Set<TipoMarca> marcasConRetardo;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        for (final (i, tipo) in TipoMarca.values.indexed) ...[
          if (i > 0) const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tipo.abreviatura,
                  style: context.text.labelSmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                Text(
                  Fmt.time(marcas[tipo]),
                  style: context.mono(
                    marcasConRetardo.contains(tipo)
                        ? colors.error
                        : colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
