import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../extensions/context_extensions.dart';
import '../theme/theme_mode_controller.dart';
import '../theme/transition/theme_transition.dart';
import 'app_toggle.dart';

/// Interruptor de tema claro/oscuro conectado al [themeModeProvider].
///
/// El cambio se anima con la transición líquida, que nace desde el propio
/// interruptor. Se puede colocar en cualquier pantalla.
class ThemeToggle extends ConsumerWidget {
  const ThemeToggle({super.key, this.withIcons = true});

  final bool withIcons;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppToggle(
      value: context.isDark,
      semanticLabel: 'Cambiar entre modo claro y modo oscuro',
      iconOff: withIcons ? Icons.light_mode_outlined : null,
      iconOn: withIcons ? Icons.dark_mode_outlined : null,
      onChanged: (dark) {
        HapticFeedback.lightImpact();
        ThemeTransition.run(
          context,
          origin: ThemeTransition.originOf(context),
          apply: () => ref.read(themeModeProvider.notifier).setDark(dark),
        );
      },
    );
  }
}
