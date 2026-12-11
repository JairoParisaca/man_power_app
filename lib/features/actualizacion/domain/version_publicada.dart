import 'package:flutter/foundation.dart';

/// Lo que dice `version.json` del último release de GitHub. Lo genera
/// `tool/preparar_release.ps1`:
///
/// ```json
/// {"schema": 1, "versionName": "1.0.6", "build": 7,
///  "notas": ["Mascota asistente", "Avisos de vacaciones"],
///  "apks": {"arm64-v8a": {"url": "https://…/app-arm64-v8a-release.apk",
///                         "sha256": "…", "bytes": 20856309}}}
/// ```
@immutable
class VersionPublicada {
  const VersionPublicada({
    required this.versionName,
    required this.build,
    required this.notas,
    required this.apks,
  });

  factory VersionPublicada.fromJson(Map<String, dynamic> j) {
    if (j['schema'] != 1) {
      throw const FormatException('version.json: schema desconocido');
    }
    return VersionPublicada(
      versionName: j['versionName'] as String,
      build: (j['build'] as num).toInt(),
      notas: [for (final n in (j['notas'] as List? ?? const [])) '$n'],
      apks: {
        for (final MapEntry(:key, :value)
            in (j['apks'] as Map<String, dynamic>).entries)
          key: ApkPublicado.fromJson(value as Map<String, dynamic>),
      },
    );
  }

  final String versionName;

  /// Número de compilación (`version: 1.0.6+7` → 7).
  final int build;
  final List<String> notas;

  /// Por ABI (`arm64-v8a`, `armeabi-v7a`, `x86_64`).
  final Map<String, ApkPublicado> apks;

  /// El APK para este teléfono: el primer ABI que soporta (en su orden de
  /// preferencia) y que esté publicado.
  ApkPublicado? apkPara(List<String> abis) {
    for (final abi in abis) {
      if (apks[abi] case final apk?) return apk;
    }
    return null;
  }

  /// Con APKs por ABI el versionCode es `1000 × ABI + build`: lo que se
  /// compara es el build.
  static int buildDe(int versionCode) => versionCode % 1000;

  bool esMasNuevaQue(int versionCodeInstalado) =>
      build > buildDe(versionCodeInstalado);
}

@immutable
class ApkPublicado {
  const ApkPublicado({
    required this.url,
    required this.sha256,
    required this.bytes,
  });

  factory ApkPublicado.fromJson(Map<String, dynamic> j) {
    final url = j['url'] as String;
    final uri = Uri.parse(url);
    // Solo descargas seguras desde GitHub.
    if (uri.scheme != 'https' || uri.host != 'github.com') {
      throw FormatException('URL no permitida: $url');
    }
    final sha = (j['sha256'] as String).toLowerCase();
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(sha)) {
      throw const FormatException('sha256 inválido');
    }
    return ApkPublicado(
      url: url,
      sha256: sha,
      bytes: (j['bytes'] as num).toInt(),
    );
  }

  final String url;
  final String sha256;
  final int bytes;
}
