import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import '../theme/tokens/app_spacing.dart';
import 'tap_scale.dart';

/// Lista agrupada estilo iOS: superficie tonal sin borde, radio 16 y
/// separadores finos entre filas.
class GroupedList extends StatelessWidget {
  const GroupedList({super.key, required this.children, this.header});

  final List<Widget> children;

  /// Encabezado pequeño opcional sobre el grupo ("Apariencia").
  final String? header;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final group = ClipRRect(
      borderRadius: AppRadius.lgAll,
      child: ColoredBox(
        color: colors.surfaceContainerLow,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(),
              children[i],
            ],
          ],
        ),
      ),
    );

    if (header == null) return group;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text(
            header!,
            style: context.text.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        group,
      ],
    );
  }
}

/// Fila suelta de un grupo, para listas largas dentro de un
/// [PageScrollView]: cada fila es un elemento propio del ListView, así que
/// solo se construyen las visibles. Se ve igual que una [GroupedList].
/// Usar [GroupedRow.rows] para armar el grupo.
class GroupedRow extends StatelessWidget {
  const GroupedRow({
    super.key,
    required this.child,
    required this.first,
    required this.last,
  });

  final Widget child;
  final bool first;
  final bool last;

  /// Envuelve [children] como filas de un mismo grupo.
  static List<Widget> rows(List<Widget> children) => [
    for (var i = 0; i < children.length; i++)
      GroupedRow(
        first: i == 0,
        last: i == children.length - 1,
        child: children[i],
      ),
  ];

  @override
  Widget build(BuildContext context) {
    const r = Radius.circular(AppRadius.lg);
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        top: first ? r : Radius.zero,
        bottom: last ? r : Radius.zero,
      ),
      child: ColoredBox(
        color: context.colors.surfaceContainerLow,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [if (!first) const Divider(), child],
        ),
      ),
    );
  }
}

/// Fila de una [GroupedList]: ícono + título (+ subtítulo) + elemento final.
class GroupedTile extends StatelessWidget {
  const GroupedTile({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.trailing,
    this.onTap,
    this.titleStyle,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final content = Padding(
      padding: AppSpacing.groupedRow,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: iconColor ?? colors.primary),
            const SizedBox(width: AppSpacing.md),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: titleStyle ?? context.text.bodyLarge),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: context.text.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AppSpacing.md),
            trailing!,
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return TapScale(onTap: onTap, child: content);
  }
}
