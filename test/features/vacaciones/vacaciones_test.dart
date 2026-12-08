import 'package:flutter_test/flutter_test.dart';
import 'package:man_power_app/core/errors/app_exception.dart';
import 'package:man_power_app/features/vacaciones/data/mock_vacaciones_repository.dart';
import 'package:man_power_app/features/vacaciones/domain/vacaciones.dart';

void main() {
  group('calcularDiasSolicitados', () {
    test('cuenta ambos extremos', () {
      expect(
        calcularDiasSolicitados(DateTime(2026, 12, 28), DateTime(2026, 12, 30)),
        3,
      );
      expect(
        calcularDiasSolicitados(DateTime(2026, 12, 28), DateTime(2026, 12, 28)),
        1,
      );
    });

    test('rango invertido devuelve 0', () {
      expect(
        calcularDiasSolicitados(DateTime(2026, 12, 30), DateTime(2026, 12, 28)),
        0,
      );
    });
  });

  group('MockVacacionesRepository', () {
    test('saldo inicial: 14 asignados, 1 usado, 13 disponibles', () async {
      final saldo = await MockVacacionesRepository().obtenerSaldo();
      expect(saldo.asignados, 14);
      expect(saldo.usados, 1);
      expect(saldo.disponibles, 13);
    });

    test('una solicitud pendiente reserva días del saldo', () async {
      final repo = MockVacacionesRepository();
      final s = await repo.solicitarVacaciones(
        inicio: DateTime(2027, 1, 4),
        fin: DateTime(2027, 1, 6),
      );
      expect(s.estado, EstadoSolicitud.pendiente);
      expect(s.folio, 'VAC-205');
      final saldo = await repo.obtenerSaldo();
      expect(saldo.disponibles, 10);
    });

    test('rechaza solicitudes que exceden el máximo', () {
      expect(
        () => MockVacacionesRepository().solicitarVacaciones(
          inicio: DateTime(2027, 1, 1),
          fin: DateTime(2027, 1, 20),
        ),
        throwsA(isA<AppException>()),
      );
    });
  });
}
