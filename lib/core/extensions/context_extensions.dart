import 'package:flutter/material.dart';

import '../theme/app_typography.dart';
import '../theme/kais_colors.dart';

/// Accesos cortos al tema desde cualquier widget.
extension ThemeContext on BuildContext {
  ThemeData get theme => Theme.of(this);
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
  KaisColors get kais => Theme.of(this).extension<KaisColors>()!;
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  /// Estilo mono-md (horas, folios) en el color indicado.
  TextStyle mono([Color? color]) =>
      AppTypography.mono(color ?? Theme.of(this).colorScheme.onSurface);
}
