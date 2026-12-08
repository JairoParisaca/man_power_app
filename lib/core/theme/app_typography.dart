import 'package:flutter/material.dart';

/// Escala tipográfica de la app.
///
/// No se define ninguna `fontFamily`: Flutter usa automáticamente la fuente
/// del sistema operativo (San Francisco en iOS, Roboto / fuente del sistema
/// en Android). Así las letras se sienten nativas en cada plataforma y
/// respetan el tamaño de texto configurado por el usuario.
///
/// Los tamaños e interlineados vienen del sistema de diseño KAIS. Los roles
/// "display/headline" (Alata en el boceto) usan peso semibold para conservar
/// la presencia visual con la fuente del sistema.
abstract final class AppTypography {
  static const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

  static TextTheme textTheme(Color onSurface) {
    TextStyle s(
      double size,
      double height,
      FontWeight weight,
      double spacing,
    ) => TextStyle(
      fontSize: size,
      height: height / size,
      fontWeight: weight,
      letterSpacing: spacing,
      color: onSurface,
      leadingDistribution: TextLeadingDistribution.even,
    );

    return TextTheme(
      // display-lg / display-lg-mobile
      displayLarge: s(40, 48, FontWeight.w600, -0.5),
      displayMedium: s(30, 36, FontWeight.w600, -0.25),
      displaySmall: s(28, 34, FontWeight.w600, -0.2),
      // headline-lg / headline-md
      headlineLarge: s(28, 34, FontWeight.w700, -0.2),
      headlineMedium: s(22, 28, FontWeight.w600, 0),
      headlineSmall: s(20, 26, FontWeight.w600, 0),
      // title-lg / title-md
      titleLarge: s(18, 24, FontWeight.w600, 0),
      titleMedium: s(16, 22, FontWeight.w600, 0),
      titleSmall: s(14, 20, FontWeight.w600, 0),
      // body-lg / body-md
      bodyLarge: s(16, 24, FontWeight.w400, 0),
      bodyMedium: s(14, 20, FontWeight.w400, 0),
      bodySmall: s(12, 16, FontWeight.w400, 0),
      // label-lg / label-md / label-sm
      labelLarge: s(14, 20, FontWeight.w600, 0.1),
      labelMedium: s(12, 16, FontWeight.w600, 0.2),
      labelSmall: s(11, 14, FontWeight.w500, 0.3),
    );
  }

  /// Estilo para horas, folios y códigos de empleado (mono-md en el boceto).
  /// Se usa la fuente del sistema con cifras tabulares para que los números
  /// queden alineados.
  static TextStyle mono(Color color) => TextStyle(
    fontSize: 14,
    height: 20 / 14,
    fontWeight: FontWeight.w500,
    color: color,
    fontFeatures: _tabular,
  );

  /// Aplica cifras tabulares a cualquier estilo.
  static TextStyle tabular(TextStyle style) =>
      style.copyWith(fontFeatures: _tabular);
}
