import 'package:flutter/services.dart';

/// Lo que el actualizador necesita del sistema (Android). Se reemplaza en
/// pruebas.
abstract interface class PlataformaActualizacion {
  /// `false` fuera de Android: no hay actualizador.
  bool get disponible;
  Future<int> versionCode();
  Future<List<String>> abis();
  Future<String> carpeta();
  Future<String> sha256(String path);
  Future<bool> puedeInstalar();
  Future<void> pedirPermiso();
  Future<void> instalar(String path);
  Future<void> abrirUrl(String url);
}

/// Canal `kais/actualizacion` (ver `MainActivity.kt`).
class CanalActualizacion implements PlataformaActualizacion {
  const CanalActualizacion({required this.disponible});

  static const _canal = MethodChannel('kais/actualizacion');

  @override
  final bool disponible;

  @override
  Future<int> versionCode() async =>
      (await _canal.invokeMethod<num>('versionCode'))!.toInt();

  @override
  Future<List<String>> abis() async =>
      (await _canal.invokeListMethod<String>('abis')) ?? const [];

  @override
  Future<String> carpeta() async =>
      (await _canal.invokeMethod<String>('carpeta'))!;

  @override
  Future<String> sha256(String path) async =>
      (await _canal.invokeMethod<String>('sha256', {'path': path}))!;

  @override
  Future<bool> puedeInstalar() async =>
      (await _canal.invokeMethod<bool>('puedeInstalar')) ?? false;

  @override
  Future<void> pedirPermiso() => _canal.invokeMethod('pedirPermiso');

  @override
  Future<void> instalar(String path) =>
      _canal.invokeMethod('instalar', {'path': path});

  @override
  Future<void> abrirUrl(String url) =>
      _canal.invokeMethod('abrirUrl', {'url': url});
}
