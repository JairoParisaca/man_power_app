import 'asistencia.dart';

abstract interface class AsistenciasRepository {
  /// `GET /mis-asistencias`: resumen y jornadas del periodo.
  Future<ReporteAsistencias> obtenerReporte(PeriodoAsistencia periodo);

  /// `GET /mis-asistencias/marcaciones`: marcas crudas paginadas.
  Future<PaginaMarcaciones> obtenerMarcaciones(
    PeriodoAsistencia periodo, {
    int page = 1,
    int limit = 30,
  });
}
