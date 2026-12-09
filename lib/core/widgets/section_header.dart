import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import '../theme/tokens/app_spacing.dart';

/// Título de sección con texto/acción alineado a la derecha.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.trailing,
    this.large = false,
  });

  final String title;
  final Widget? trailing;

  /// `true` = título de página (headline-lg); `false` = título de sección (title-lg).
  final bool large;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Text(
            title,
            style: large ? context.text.headlineLarge : context.text.titleLarge,
          ),
        ),
        if (trailing != null) ...[
          const SizedBox(width: AppSpacing.sm),
          trailing!,
        ],
      ],
    );
  }
}

/// Texto auxiliar pequeño (label-md, on-surface-variant).
class CaptionText extends StatelessWidget {
  const CaptionText(this.text, {super.key, this.color, this.textAlign});

  final String text;
  final Color? color;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: textAlign,
    style: context.text.labelMedium?.copyWith(
      color: color ?? context.colors.onSurfaceVariant,
    ),
  );
}

/// Cifra destacada + etiqueta (p. ej. "13 días / Disponibles").
class StatValue extends StatelessWidget {
  const StatValue({
    super.key,
    required this.value,
    required this.label,
    this.valueStyle,
    this.valueColor,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    this.labelOnTop = false,
    this.fit = false,
  });

  final String value;
  final String label;
  final TextStyle? valueStyle;
  final Color? valueColor;
  final CrossAxisAlignment crossAxisAlignment;

  /// `true` muestra la etiqueta arriba de la cifra.
  final bool labelOnTop;

  /// `true` mantiene la cifra en una sola línea y la achica si no cabe
  /// (columnas estrechas en teléfonos pequeños).
  final bool fit;

  @override
  Widget build(BuildContext context) {
    final base = valueStyle ?? context.text.titleMedium!;
    Widget valueText = Text(
      value,
      maxLines: fit ? 1 : null,
      softWrap: !fit,
      style: base.copyWith(
        color: valueColor,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
    if (fit) {
      valueText = FittedBox(
        fit: BoxFit.scaleDown,
        alignment: crossAxisAlignment == CrossAxisAlignment.end
            ? Alignment.centerRight
            : Alignment.centerLeft,
        child: valueText,
      );
    }
    final labelText = CaptionText(label);
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        labelOnTop ? labelText : valueText,
        const SizedBox(height: AppSpacing.xs),
        labelOnTop ? valueText : labelText,
      ],
    );
  }
}
