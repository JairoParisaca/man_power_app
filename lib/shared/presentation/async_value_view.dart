import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/errors/app_exception.dart';
import '../../core/extensions/context_extensions.dart';
import '../../core/theme/tokens/app_spacing.dart';
import '../../core/widgets/widgets.dart';

/// Pinta un [AsyncValue] con estados de carga y error consistentes. Un error
/// nunca se muestra como lista vacía o saldo cero.
class AsyncValueView<T> extends StatelessWidget {
  const AsyncValueView({
    super.key,
    required this.value,
    required this.data,
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      skipLoadingOnReload: true,
      data: data,
      loading: () => const Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Center(child: CircularProgressIndicator.adaptive()),
      ),
      error: (e, _) => ErrorMessage(error: e, onRetry: onRetry),
    );
  }
}

/// Mensaje de error con reintento opcional.
class ErrorMessage extends StatelessWidget {
  const ErrorMessage({super.key, required this.error, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  static String texto(Object e) => e is AppException
      ? e.message
      : 'No pudimos cargar la información. Inténtalo de nuevo.';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            texto(error),
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.error,
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: LinkButton(label: 'Reintentar', onPressed: onRetry!),
            ),
          ],
        ],
      ),
    );
  }
}
