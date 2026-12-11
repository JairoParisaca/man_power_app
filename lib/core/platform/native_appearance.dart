import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Comunica a iOS el modo de tema elegido en la app (sistema/claro/oscuro).
///
/// Las vistas nativas (la barra Liquid Glass de iOS 26) siguen el estilo de
/// la ventana de la app, no el tema de Flutter. Afecta solo a esta app: el
/// ajuste del sistema y las demás apps no cambian. En modo sistema se quita
/// el forzado para que la app vuelva a seguir al iPhone.
abstract final class NativeAppearance {
  static const _channel = MethodChannel('kais/appearance');
  static ThemeMode? _last;

  /// Envía el modo solo si cambió. No hace nada fuera de iOS.
  static void sync(ThemeMode mode) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) return;
    if (mode == _last) return;
    _last = mode;
    _send(mode.name); // 'system' | 'light' | 'dark'
  }

  static Future<void> _send(String style) async {
    try {
      await _channel.invokeMethod<void>('setStyle', style);
    } on Exception {
      // Sin canal nativo (pruebas, versiones antiguas): se ignora.
    }
  }
}
