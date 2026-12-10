import 'package:flutter/material.dart';

/// Paleta base del sistema de diseño "KAIS Bienestar Laboral".
///
/// Fuente única de verdad para todos los colores de la app. Si cambia la
/// marca o se agrega un nuevo tema (p. ej. alto contraste), solo hay que
/// tocar este archivo: el resto de la app lee los colores desde
/// `Theme.of(context).colorScheme` o desde la extensión [KaisColors].
abstract final class AppPalette {
  // ── Marca ────────────────────────────────────────────────────────────────
  static const Color kaisGreen = Color(0xFF064E3B);
  static const Color success = Color(0xFF15803D);
  static const Color warning = Color(0xFFB45309);

  /// Versiones claras para tema oscuro (se leen sobre fondo oscuro).
  static const Color successDark = Color(0xFF4ADE80);
  static const Color warningDark = Color(0xFFFB923C);

  /// Amarillo de "pendiente": oscuro en tema claro para que se lea sobre
  /// fondo blanco, brillante en tema oscuro.
  static const Color pendingLight = Color(0xFF9A7B00);
  static const Color pendingDark = Color(0xFFFACC15);

  // ── Modo claro ──────────────────────────────────────────────────────────
  static const ColorScheme light = ColorScheme(
    brightness: Brightness.light,
    primary: Color(0xFF003527),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFF064E3B),
    onPrimaryContainer: Color(0xFF80BEA6),
    secondary: Color(0xFF4C6359),
    onSecondary: Color(0xFFFFFFFF),
    secondaryContainer: Color(0xFFCCE6D9),
    onSecondaryContainer: Color(0xFF50685D),
    tertiary: Color(0xFF4F1F19),
    onTertiary: Color(0xFFFFFFFF),
    tertiaryContainer: Color(0xFF6B342D),
    onTertiaryContainer: Color(0xFFEA9E93),
    error: Color(0xFFBA1A1A),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFFDAD6),
    onErrorContainer: Color(0xFF93000A),
    surface: Color(0xFFF8FAF6),
    onSurface: Color(0xFF191C1B),
    surfaceDim: Color(0xFFD8DBD7),
    surfaceBright: Color(0xFFF8FAF6),
    surfaceContainerLowest: Color(0xFFFFFFFF),
    surfaceContainerLow: Color(0xFFF2F4F1),
    surfaceContainer: Color(0xFFECEEEB),
    surfaceContainerHigh: Color(0xFFE7E9E5),
    surfaceContainerHighest: Color(0xFFE1E3E0),
    onSurfaceVariant: Color(0xFF404944),
    outline: Color(0xFF707974),
    outlineVariant: Color(0xFFBFC9C3),
    inverseSurface: Color(0xFF2E312F),
    onInverseSurface: Color(0xFFEFF1EE),
    inversePrimary: Color(0xFF95D3BA),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
  );

  // ── Modo oscuro ─────────────────────────────────────────────────────────
  static const ColorScheme dark = ColorScheme(
    brightness: Brightness.dark,
    primary: Color(0xFF95D3BA),
    onPrimary: Color(0xFF003829),
    primaryContainer: Color(0xFF064E3B),
    onPrimaryContainer: Color(0xFF80BEA6),
    secondary: Color(0xFFB3CCC0),
    onSecondary: Color(0xFF1F352C),
    secondaryContainer: Color(0xFF374E44),
    onSecondaryContainer: Color(0xFFA5BEB2),
    tertiary: Color(0xFFFFB4A9),
    onTertiary: Color(0xFF53211B),
    tertiaryContainer: Color(0xFF6B342D),
    onTertiaryContainer: Color(0xFFEA9E93),
    error: Color(0xFFFFB4AB),
    onError: Color(0xFF690005),
    errorContainer: Color(0xFF93000A),
    onErrorContainer: Color(0xFFFFDAD6),
    surface: Color(0xFF111412),
    onSurface: Color(0xFFE1E3E0),
    surfaceDim: Color(0xFF111412),
    surfaceBright: Color(0xFF373A38),
    surfaceContainerLowest: Color(0xFF0C0F0D),
    surfaceContainerLow: Color(0xFF191C1B),
    surfaceContainer: Color(0xFF1D201E),
    surfaceContainerHigh: Color(0xFF272B29),
    surfaceContainerHighest: Color(0xFF323533),
    onSurfaceVariant: Color(0xFFBFC9C3),
    outline: Color(0xFF89938D),
    outlineVariant: Color(0xFF404944),
    inverseSurface: Color(0xFFE1E3E0),
    onInverseSurface: Color(0xFF2E312F),
    inversePrimary: Color(0xFF2B6954),
    shadow: Color(0xFF000000),
    scrim: Color(0xFF000000),
  );
}
