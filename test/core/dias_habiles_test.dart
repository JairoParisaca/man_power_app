import 'package:flutter_test/flutter_test.dart';
import 'package:man_power_app/core/utils/dias_habiles.dart';

void main() {
  test('salta fines de semana', () {
    final sabado = DateTime(2026, 12, 12);
    expect(sabado.esFinDeSemana, isTrue);
    expect(sabado.habilSiguiente, DateTime(2026, 12, 14));
    expect(DateTime(2026, 12, 10).sumarHabiles(2), DateTime(2026, 12, 14));
    expect(DateTime(2026, 12, 9).habilSiguiente, DateTime(2026, 12, 9));
  });
}
