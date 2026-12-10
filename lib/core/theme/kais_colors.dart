import 'package:flutter/material.dart';

import 'tokens/app_palette.dart';

/// Colores semánticos propios de KAIS que no existen en [ColorScheme].
///
/// Para agregar un nuevo color semántico: añade el campo aquí, en
/// [KaisColors.light]/[KaisColors.dark], en `copyWith` y en `lerp`.
@immutable
class KaisColors extends ThemeExtension<KaisColors> {
  const KaisColors({
    required this.brand,
    required this.success,
    required this.warning,
    required this.pending,
    required this.onTime,
    required this.late,
    required this.glass,
    required this.toggleTrackOff,
    required this.toggleTrackOn,
    required this.toggleThumb,
  });

  final Color brand;
  final Color success;
  final Color warning;

  /// Algo que aún falta hacer hoy (p. ej. la marca de salida): amarillo.
  final Color pending;

  /// Estado "A tiempo" / "Aprobada".
  final Color onTime;

  /// Estado "Retardo" / "Cancelada".
  final Color late;

  /// Fondo translúcido de barra superior y barra de navegación.
  final Color glass;

  final Color toggleTrackOff;
  final Color toggleTrackOn;
  final Color toggleThumb;

  static final KaisColors light = KaisColors(
    brand: AppPalette.kaisGreen,
    success: AppPalette.success,
    warning: AppPalette.warning,
    pending: AppPalette.pendingLight,
    onTime: AppPalette.light.primary,
    late: AppPalette.light.error,
    glass: AppPalette.light.surface.withValues(alpha: 0.8),
    toggleTrackOff: AppPalette.light.surfaceContainerHighest,
    toggleTrackOn: AppPalette.light.primary,
    toggleThumb: AppPalette.light.surfaceContainerLowest,
  );

  static final KaisColors dark = KaisColors(
    brand: AppPalette.kaisGreen,
    success: AppPalette.successDark,
    warning: AppPalette.warningDark,
    pending: AppPalette.pendingDark,
    onTime: AppPalette.dark.primary,
    late: AppPalette.dark.error,
    glass: AppPalette.dark.surface.withValues(alpha: 0.8),
    toggleTrackOff: AppPalette.dark.surfaceContainerHighest,
    toggleTrackOn: AppPalette.dark.primary,
    toggleThumb: AppPalette.dark.surfaceContainerLowest,
  );

  @override
  KaisColors copyWith({
    Color? brand,
    Color? success,
    Color? warning,
    Color? pending,
    Color? onTime,
    Color? late,
    Color? glass,
    Color? toggleTrackOff,
    Color? toggleTrackOn,
    Color? toggleThumb,
  }) {
    return KaisColors(
      brand: brand ?? this.brand,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      pending: pending ?? this.pending,
      onTime: onTime ?? this.onTime,
      late: late ?? this.late,
      glass: glass ?? this.glass,
      toggleTrackOff: toggleTrackOff ?? this.toggleTrackOff,
      toggleTrackOn: toggleTrackOn ?? this.toggleTrackOn,
      toggleThumb: toggleThumb ?? this.toggleThumb,
    );
  }

  @override
  KaisColors lerp(ThemeExtension<KaisColors>? other, double t) {
    if (other is! KaisColors) return this;
    return KaisColors(
      brand: Color.lerp(brand, other.brand, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      pending: Color.lerp(pending, other.pending, t)!,
      onTime: Color.lerp(onTime, other.onTime, t)!,
      late: Color.lerp(late, other.late, t)!,
      glass: Color.lerp(glass, other.glass, t)!,
      toggleTrackOff: Color.lerp(toggleTrackOff, other.toggleTrackOff, t)!,
      toggleTrackOn: Color.lerp(toggleTrackOn, other.toggleTrackOn, t)!,
      toggleThumb: Color.lerp(toggleThumb, other.toggleThumb, t)!,
    );
  }
}
