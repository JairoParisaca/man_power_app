import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Metadatos de la app visibles para el usuario. La versión y quién la
/// publica se leen del `pubspec.yaml` (`version` y `publish_to`), que se
/// empaqueta como asset.
class AppInfo {
  const AppInfo({required this.version, required this.publisher});

  /// `version: 1.0.1+2` → `1.0.1`; `publish_to: 'jairo.fpl'` → `jairo.fpl`.
  factory AppInfo.fromPubspec(String pubspec) {
    String? valor(String clave) {
      final m = RegExp(
        '^$clave:'
        r'''\s*['"]?([^'"\s#]+)''',
        multiLine: true,
      ).firstMatch(pubspec);
      return m?.group(1);
    }

    return AppInfo(
      version: (valor('version') ?? '').split('+').first,
      publisher: valor('publish_to') ?? '',
    );
  }

  /// Lee el `pubspec.yaml` empaquetado.
  static Future<AppInfo> load() async =>
      AppInfo.fromPubspec(await rootBundle.loadString('pubspec.yaml'));

  static const String name = 'KAIS Bienestar Laboral';

  /// Versión sin número de compilación (p. ej. `1.0.1`).
  final String version;

  /// Valor de `publish_to`.
  final String publisher;

  /// Versión para mostrar: `v1.0.1`.
  String get versionVisible => version.isEmpty ? '—' : 'v$version';
}

/// Se sobreescribe al arrancar con [AppInfo.load] (ver `app/bootstrap.dart`).
final appInfoProvider = Provider<AppInfo>(
  (ref) => const AppInfo(version: '', publisher: ''),
);
