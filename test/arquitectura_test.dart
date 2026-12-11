import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Reglas de dependencias de los módulos nuevos (ver README, "Notificaciones,
/// avisos y mascota"). El código anterior aún tiene dependencias cruzadas que
/// no se migran aquí; esta prueba impide que los módulos nuevos las sumen.
void main() {
  final lib = Directory('lib').absolute.path.replaceAll(r'\', '/');

  /// Imports del proyecto en [archivo], como rutas relativas a `lib/`.
  List<String> importsDe(File archivo) {
    final dir = archivo.parent.absolute.path.replaceAll(r'\', '/');
    final rutas = <String>[];
    final patron = RegExp(
      r'''^(?:import|export)\s+'([^']+)'.*;''',
      multiLine: true,
    );
    for (final m in patron.allMatches(archivo.readAsStringSync())) {
      final uri = m.group(1)!;
      if (uri.startsWith('package:man_power_app/')) {
        rutas.add(uri.substring('package:man_power_app/'.length));
      } else if (!uri.contains(':')) {
        final abs = Uri.file('$dir/').resolve(uri).toFilePath(windows: false);
        final norm = abs.replaceAll(r'\', '/');
        final i = norm.indexOf('/lib/');
        if (i >= 0) rutas.add(norm.substring(i + 5));
      } else if (uri.startsWith('package:')) {
        rutas.add(uri);
      }
    }
    return rutas;
  }

  Iterable<File> dartEn(String carpeta) {
    final d = Directory('$lib/$carpeta');
    if (!d.existsSync()) return const [];
    return d
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'));
  }

  void comprobar(String carpeta, bool Function(String import) prohibido) {
    final violaciones = <String>[];
    for (final f in dartEn(carpeta)) {
      for (final i in importsDe(f)) {
        if (prohibido(i)) violaciones.add('${f.path} → $i');
      }
    }
    expect(violaciones, isEmpty, reason: 'Dependencias no permitidas');
  }

  test('la prueba entiende imports relativos', () {
    final f = File('$lib/features/avisos/presentation/mascota_flotante.dart');
    expect(
      importsDe(f),
      contains('shared/presentation/mascota/mascota_avatar.dart'),
    );
  });

  test('shared/ de avisos y mascota no depende de features/ ni de app/', () {
    for (final c in ['shared/domain/avisos', 'shared/presentation/mascota']) {
      comprobar(c, (i) => i.startsWith('features/') || i.startsWith('app/'));
    }
  });

  test('la bandeja no conoce app/ ni otras funciones', () {
    comprobar(
      'features/avisos',
      (i) =>
          i.startsWith('app/') ||
          (i.startsWith('features/') && !i.startsWith('features/avisos/')),
    );
  });

  test('solo mascota_avatar.dart importa Blobatar', () {
    final usan = [
      for (final f in dartEn(''))
        if (importsDe(f).any((i) => i.startsWith('package:blobatar/')))
          f.path.replaceAll(r'\', '/').split('/lib/').last,
    ];
    expect(usan, ['shared/presentation/mascota/mascota_avatar.dart']);
  });
}
