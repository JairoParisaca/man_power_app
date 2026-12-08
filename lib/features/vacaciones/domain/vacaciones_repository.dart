import 'vacaciones.dart';

abstract interface class VacacionesRepository {
  /// `GET /vacaciones/mi-cuenta`. Devuelve `null` si el empleado no tiene
  /// una cuenta activa (404), que no es lo mismo que saldo cero.
  Future<CuentaVacaciones?> obtenerCuenta();

  /// `GET /vacaciones/mis-solicitudes` (ID descendente).
  Future<List<SolicitudVacaciones>> obtenerSolicitudes();

  /// `POST /vacaciones/solicitudes`. Se crea en PENDIENTE.
  Future<SolicitudVacaciones> solicitarVacaciones({
    required List<DiaSolicitud> dias,
    String? motivo,
  });

  /// `PATCH /vacaciones/mis-solicitudes/:id`: reemplaza días y motivo.
  Future<SolicitudVacaciones> editarSolicitud(
    int id, {
    required List<DiaSolicitud> dias,
    String? motivo,
  });

  /// `POST /vacaciones/mis-solicitudes/:id/anular`.
  Future<SolicitudVacaciones> anularSolicitud(int id, {required String motivo});

  /// `POST /vacaciones/mis-solicitudes/:id/reprogramar`: devuelve la NUEVA
  /// solicitud; la original pasa a REPROGRAMADA.
  Future<SolicitudVacaciones> reprogramarSolicitud(
    int id, {
    required List<DiaSolicitud> dias,
    required String motivo,
  });
}
