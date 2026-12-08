import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../domain/vacaciones.dart';
import '../domain/vacaciones_repository.dart';

class ApiVacacionesRepository implements VacacionesRepository {
  const ApiVacacionesRepository(this._api);

  final ApiClient _api;

  static SolicitudVacaciones _solicitud(dynamic json) =>
      SolicitudVacaciones.fromJson(json as Map<String, dynamic>);

  static Map<String, dynamic> _body(List<DiaSolicitud> dias, String? motivo) {
    final m = motivo?.trim();
    return {
      'dias': [for (final d in dias) d.toJson()],
      if (m != null && m.isNotEmpty) 'motivo': m,
    };
  }

  @override
  Future<CuentaVacaciones?> obtenerCuenta() async {
    try {
      return CuentaVacaciones.fromJson(
        await _api.get('/vacaciones/mi-cuenta') as Map<String, dynamic>,
      );
    } on ApiException catch (e) {
      if (e.isNotFound) return null;
      rethrow;
    }
  }

  @override
  Future<List<SolicitudVacaciones>> obtenerSolicitudes() async =>
      ((await _api.get('/vacaciones/mis-solicitudes')) as List<dynamic>)
          .map(_solicitud)
          .toList();

  @override
  Future<SolicitudVacaciones> solicitarVacaciones({
    required List<DiaSolicitud> dias,
    String? motivo,
  }) async => _solicitud(
    await _api.post('/vacaciones/solicitudes', body: _body(dias, motivo)),
  );

  @override
  Future<SolicitudVacaciones> editarSolicitud(
    int id, {
    required List<DiaSolicitud> dias,
    String? motivo,
  }) async => _solicitud(
    await _api.patch(
      '/vacaciones/mis-solicitudes/$id',
      body: _body(dias, motivo),
    ),
  );

  @override
  Future<SolicitudVacaciones> anularSolicitud(
    int id, {
    required String motivo,
  }) async => _solicitud(
    await _api.post(
      '/vacaciones/mis-solicitudes/$id/anular',
      body: {'motivo': motivo.trim()},
    ),
  );

  @override
  Future<SolicitudVacaciones> reprogramarSolicitud(
    int id, {
    required List<DiaSolicitud> dias,
    required String motivo,
  }) async => _solicitud(
    await _api.post(
      '/vacaciones/mis-solicitudes/$id/reprogramar',
      body: _body(dias, motivo),
    ),
  );
}
