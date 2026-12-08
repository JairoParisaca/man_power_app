import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import '../theme/tokens/app_spacing.dart';
import 'primary_button.dart';

/// Campo de texto sin borde para usar dentro de una `GroupedList`
/// (ícono a la izquierda y, si es contraseña, botón para mostrar/ocultar).
class GroupedTextField extends StatefulWidget {
  const GroupedTextField({
    super.key,
    required this.controller,
    required this.hint,
    required this.icon,
    this.obscure = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
    this.focusNode,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final bool obscure;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;

  @override
  State<GroupedTextField> createState() => _GroupedTextFieldState();
}

class _GroupedTextFieldState extends State<GroupedTextField> {
  late bool _hidden = widget.obscure;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: widget.obscure ? AppSpacing.sm : AppSpacing.md,
      ),
      child: Row(
        children: [
          Icon(widget.icon, size: 20, color: colors.onSurfaceVariant),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: TextField(
              controller: widget.controller,
              focusNode: widget.focusNode,
              obscureText: _hidden,
              keyboardType: widget.keyboardType,
              textInputAction: widget.textInputAction,
              autofillHints: widget.autofillHints,
              onSubmitted: widget.onSubmitted,
              autocorrect: false,
              enableSuggestions: !widget.obscure,
              style: context.text.bodyLarge,
              decoration: InputDecoration(hintText: widget.hint),
            ),
          ),
          if (widget.obscure)
            CircleIconButton(
              icon: _hidden
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
              semanticLabel: _hidden
                  ? 'Mostrar contraseña'
                  : 'Ocultar contraseña',
              filled: false,
              onPressed: () => setState(() => _hidden = !_hidden),
            ),
        ],
      ),
    );
  }
}
