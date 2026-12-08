import 'package:flutter/material.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/tokens/app_spacing.dart';
import '../../../../core/widgets/widgets.dart';

/// Campo de motivo (3 a 500 caracteres) sobre superficie tonal.
class MotivoField extends StatelessWidget {
  const MotivoField({
    super.key,
    required this.controller,
    required this.label,
    this.hint = 'Ej. Descanso anual',
    this.onChanged,
  });

  static const minimo = 3;
  static const maximo = 500;

  final TextEditingController controller;
  final String label;
  final String hint;
  final ValueChanged<String>? onChanged;

  /// Mensaje de error, o `null` si el texto es válido. Vacío es válido solo
  /// cuando el motivo es opcional.
  static String? validar(String texto, {required bool obligatorio}) {
    final t = texto.trim();
    if (t.isEmpty) return obligatorio ? 'Escribe un motivo.' : null;
    if (t.length < minimo) {
      return 'El motivo debe tener al menos $minimo caracteres.';
    }
    if (t.length > maximo) {
      return 'El motivo no puede superar $maximo caracteres.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: AppRadius.lgAll,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CaptionText(label),
          const SizedBox(height: AppSpacing.sm),
          TextField(
            controller: controller,
            onChanged: onChanged,
            minLines: 2,
            maxLines: 4,
            maxLength: maximo,
            textCapitalization: TextCapitalization.sentences,
            style: context.text.bodyMedium,
            decoration: InputDecoration(
              hintText: hint,
              counterText: '',
              hintStyle: context.text.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
