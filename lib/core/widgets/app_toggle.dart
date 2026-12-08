import 'package:flutter/material.dart';

import '../extensions/context_extensions.dart';
import '../theme/tokens/app_spacing.dart';
import 'tap_scale.dart';

/// Interruptor del sistema de diseño (48×28, pulgar de 20).
///
/// Si [iconOff]/[iconOn] se indican, el pulgar muestra un ícono (se usa en el
/// selector de tema claro/oscuro).
class AppToggle extends StatelessWidget {
  const AppToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.iconOff,
    this.iconOn,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final IconData? iconOff;
  final IconData? iconOn;
  final String? semanticLabel;

  bool get _hasIcons => iconOff != null || iconOn != null;

  @override
  Widget build(BuildContext context) {
    final kais = context.kais;
    final colors = context.colors;
    // El interruptor con íconos (tema) usa pulgar neutro siempre, como el
    // boceto; el estándar usa on-primary cuando está encendido.
    final thumbColor = value && !_hasIcons
        ? colors.onPrimary
        : kais.toggleThumb;

    return Semantics(
      toggled: value,
      label: semanticLabel,
      child: TapScale(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        child: AnimatedContainer(
          duration: AppMotion.stateChange,
          curve: AppMotion.stateCurve,
          width: 48,
          height: 28,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: value ? kais.toggleTrackOn : kais.toggleTrackOff,
            borderRadius: AppRadius.fullAll,
          ),
          child: AnimatedAlign(
            duration: AppMotion.stateChange,
            curve: AppMotion.stateCurve,
            alignment: value ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                color: thumbColor,
                shape: BoxShape.circle,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F000000),
                    blurRadius: 2,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: _hasIcons
                  ? Icon(
                      value ? iconOn : iconOff,
                      size: 14,
                      color: colors.onSurface,
                    )
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}
