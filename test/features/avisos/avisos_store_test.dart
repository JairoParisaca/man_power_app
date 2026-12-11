import 'package:flutter_test/flutter_test.dart';
import 'package:man_power_app/features/avisos/data/avisos_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('guarda por cuenta, limpia lo de más de 90 días y tolera datos '
      'dañados', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = AvisosStore(prefs);
    final ahora = DateTime(2026, 12, 8);
    RegistroAviso r(DateTime t) => RegistroAviso(
      hablado: true,
      leido: false,
      descartado: false,
      tocado: t,
    );

    await store.guardar(7, {
      'nuevo': r(ahora.subtract(const Duration(days: 10))),
      'viejo': r(ahora.subtract(const Duration(days: 91))),
    });
    expect(store.leer(7, ahora: ahora).keys, ['nuevo']);
    expect(store.leer(7, ahora: ahora)['nuevo']!.hablado, isTrue);
    expect(store.leer(8, ahora: ahora), isEmpty);

    await prefs.setString(AvisosStore.clave(7), '{dañado');
    expect(store.leer(7, ahora: ahora), isEmpty);
    await prefs.setString(AvisosStore.clave(7), '{"schema":99}');
    expect(store.leer(7, ahora: ahora), isEmpty);
  });
}
