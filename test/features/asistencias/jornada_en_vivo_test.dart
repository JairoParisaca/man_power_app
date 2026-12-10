import 'package:flutter_test/flutter_test.dart';
import 'package:man_power_app/features/asistencias/domain/jornada_en_vivo.dart';

int h(int hora, int min) => hora * 60 + min;

void main() {
  group('minutosTrabajados', () {
    test('sin marcas es cero', () {
      expect(minutosTrabajados([null, null, null, null], ahora: h(9, 0)), 0);
    });

    test('tramo abierto cuenta hasta ahora', () {
      expect(
        minutosTrabajados([h(7, 38), null, null, null], ahora: h(10, 0)),
        142,
      );
    });

    test('en el almuerzo no suma; al volver sigue contando', () {
      final almuerzo = [h(7, 38), h(12, 5), null, null];
      expect(minutosTrabajados(almuerzo, ahora: h(12, 40)), 267);
      final tarde = [h(7, 38), h(12, 5), h(13, 3), null];
      expect(minutosTrabajados(tarde, ahora: h(14, 3)), 267 + 60);
    });

    test('jornada cerrada no depende de la hora', () {
      final cerrada = [h(7, 30), h(12, 0), h(13, 0), h(16, 30)];
      expect(minutosTrabajados(cerrada, ahora: h(20, 0)), 480);
    });
  });

  group('tonosDeMarcas', () {
    // Plantilla 07:30–12:00 / 13:00–16:30.
    final esperadas = [h(7, 30), h(12, 0), h(13, 0), h(16, 30)];
    List<TonoMarca> tonos(List<int?> m, {int? ahora}) => tonosDeMarcas(
      m,
      esperadas: esperadas,
      ahora: ahora,
      minutosRequeridos: 480,
    );

    test('entrada: verde a tiempo, naranja hasta 15 min, roja después', () {
      expect(tonos([h(7, 30), null, null, null]).first, TonoMarca.bien);
      expect(tonos([h(7, 31), null, null, null]).first, TonoMarca.tolerancia);
      expect(tonos([h(7, 45), null, null, null]).first, TonoMarca.tolerancia);
      expect(tonos([h(7, 46), null, null, null]).first, TonoMarca.mal);
    });

    test('almuerzo marcado verde; salida faltante amarilla', () {
      expect(tonos([h(7, 20), h(12, 5), h(13, 3), null], ahora: h(15, 0)), [
        TonoMarca.bien,
        TonoMarca.bien,
        TonoMarca.bien,
        TonoMarca.falta,
      ]);
    });

    test('almuerzo sin marcar: pendiente en su horario, rojo al vencer', () {
      final m = [h(7, 20), null, null, null];
      expect(tonos(m, ahora: h(12, 30)).sublist(1, 3), [
        TonoMarca.pendiente,
        TonoMarca.pendiente,
      ]);
      // A las 13:01 venció la salida a almorzar; el regreso tiene hasta 13:15.
      expect(tonos(m, ahora: h(13, 1)).sublist(1, 3), [
        TonoMarca.mal,
        TonoMarca.pendiente,
      ]);
      expect(tonos(m, ahora: h(13, 16)).sublist(1, 3), [
        TonoMarca.mal,
        TonoMarca.mal,
      ]);
    });

    test('sin ninguna marca todo queda pendiente', () {
      expect(
        tonos([null, null, null, null], ahora: h(9, 0)),
        everyElement(TonoMarca.pendiente),
      );
    });

    test('salida roja con menos de 8 h y verde al completarlas', () {
      expect(
        tonos([h(7, 30), h(12, 0), h(13, 0), h(16, 29)]).last,
        TonoMarca.mal,
      );
      expect(
        tonos([h(7, 30), h(12, 0), h(13, 0), h(16, 30)]).last,
        TonoMarca.bien,
      );
    });

    test('sin hora esperada la entrada marcada es verde', () {
      expect(tonosDeMarcas([h(9, 0), null]).first, TonoMarca.bien);
    });
  });

  test('formato horas y minutos', () {
    expect(horasMinutos(0), '0h 00m');
    expect(horasMinutos(275), '4h 35m');
  });
}
