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
  });

  final String value;
  final String label;
  final TextStyle? valueStyle;
  final Color? valueColor;
  final CrossAxisAlignment crossAxisAlignment;

  /// `true` muestra la etiqueta arriba de la cifra.
  final bool labelOnTop;

  @override
  Widget build(BuildContext context) {
    final base = valueStyle ?? context.text.titleMedium!;
    final valueText = Text(
      value,
      style: base.copyWith(
        color: valueColor,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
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
