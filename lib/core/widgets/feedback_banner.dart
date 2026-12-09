import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import '../theme/tokens/app_spacing.dart';

enum FeedbackType { success, warning, error }

/// Mensaje de confirmación, aviso o error en línea, con aparición animada.
class FeedbackBanner extends StatelessWidget {
  const FeedbackBanner({
    super.key,
    required this.message,
    required this.type,
    this.textAlign = TextAlign.center,
  });

  final String? message;
  final FeedbackType type;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (bg, fg) = switch (type) {
      FeedbackType.success => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      FeedbackType.warning => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      FeedbackType.error => (colors.errorContainer, colors.onErrorContainer),
    };

    return AnimatedSize(
      duration: AppMotion.surfaceEnter,
      curve: AppMotion.enterCurve,
      alignment: Alignment.topCenter,
      child: message == null
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm + 2,
                ),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: AppRadius.lgAll,
                ),
                child: Text(
                  message!,
                  textAlign: textAlign,
                  style: context.text.bodyMedium?.copyWith(color: fg),
                ),
              ),
            ),
    );
  }
}
