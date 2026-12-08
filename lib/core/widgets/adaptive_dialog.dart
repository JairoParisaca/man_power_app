import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';

/// Diálogo de confirmación con estilo nativo (Cupertino en iOS, Material en
/// Android). Devuelve `true` si el usuario confirma.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancelar',
  bool destructive = false,
}) async {
  final result = await showAdaptiveDialog<bool>(
    context: context,
    builder: (ctx) {
      final platform = Theme.of(ctx).platform;
      final isCupertino =
          platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;

      Widget action(String label, bool value, {bool isDestructive = false}) {
        if (isCupertino) {
          return CupertinoDialogAction(
            isDestructiveAction: isDestructive,
            isDefaultAction: !value,
            onPressed: () => Navigator.pop(ctx, value),
            child: Text(label),
          );
        }
        return TextButton(
          onPressed: () => Navigator.pop(ctx, value),
          child: Text(
            label,
            style: TextStyle(
              color: isDestructive ? ctx.colors.error : ctx.colors.primary,
            ),
          ),
        );
      }

      return AlertDialog.adaptive(
        title: Text(title),
        content: Text(message),
        actions: [
          action(cancelLabel, false),
          action(confirmLabel, true, isDestructive: destructive),
        ],
      );
    },
  );
  return result ?? false;
}
