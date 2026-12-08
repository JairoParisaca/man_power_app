import 'vacaciones.dart';

abstract interface class VacacionesRepository {
  Future<SaldoVacaciones> obtenerSaldo();

  Future<List<SolicitudVacaciones>> obtenerSolicitudes();

  Future<SolicitudVacaciones> solicitarVacaciones({
    required DateTime inicio,
    required DateTime fin,
    String? nota,
  });
}
