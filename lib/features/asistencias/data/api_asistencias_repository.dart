import '../../../core/network/api_client.dart';
import '../domain/asistencia.dart';
import '../domain/asistencias_repository.dart';

class ApiAsistenciasRepository implements AsistenciasRepository {
  const ApiAsistenciasRepository(this._api);

  final ApiClient _api;

  @override
  Future<ReporteAsistencias> obtenerReporte(PeriodoAsistencia periodo) async =>
      ReporteAsistencias.fromJson(
        await _api.get('/mis-asistencias', query: periodo.toQuery())
            as Map<String, dynamic>,
      );

  @override
  Future<PaginaMarcaciones> obtenerMarcaciones(
    PeriodoAsistencia periodo, {
    int page = 1,
    int limit = 30,
  }) async => PaginaMarcaciones.fromJson(
    await _api.get(
      '/mis-asistencias/marcaciones',
      query: {...periodo.toQuery(), 'page': '$page', 'limit': '$limit'},
    ) as Map<String, dynamic>,
  );
}
