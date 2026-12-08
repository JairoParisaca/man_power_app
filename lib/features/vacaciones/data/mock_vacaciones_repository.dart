import '../../../core/errors/app_exception.dart';
import '../../../shared/data/mock_empleado.dart';
import '../domain/vacaciones.dart';
import '../domain/vacaciones_repository.dart';

class MockVacacionesRepository implements VacacionesRepository {
  static const _asignados = 14;
  static const _maxPorSolicitud = 13;

  int _siguienteFolio = 205;

  final List<SolicitudVacaciones> _solicitudes = [
    SolicitudVacaciones(
      folio: 'VAC-189',
      inicio: DateTime(2026, 10, 16),
      fin: DateTime(2026, 10, 16),
      dias: 1,
      estado: EstadoSolicitud.aprobada,
    ),
    SolicitudVacaciones(
      folio: 'VAC-142',
      inicio: DateTime(2026, 7, 10),
      fin: DateTime(2026, 7, 11),
      dias: 2,
      estado: EstadoSolicitud.cancelada,
      diasHabiles: true,
    ),
  ];

  SaldoVacaciones _saldo() {
    int suma(EstadoSolicitud e) =>
        _solicitudes.where((s) => s.estado == e).fold(0, (t, s) => t + s.dias);
    return SaldoVacaciones(
      periodo: DateTime.now().year,
      asignados: _asignados,
      usados: suma(EstadoSolicitud.aprobada),
      reservados: suma(EstadoSolicitud.pendiente),
      maxPorSolicitud: _maxPorSolicitud,
    );
  }

  @override
  Future<SaldoVacaciones> obtenerSaldo() async {
    await Future<void>.delayed(mockLatency);
    return _saldo();
  }

  @override
  Future<List<SolicitudVacaciones>> obtenerSolicitudes() async {
    await Future<void>.delayed(mockLatency);
    final lista = [..._solicitudes]
      ..sort((a, b) => b.inicio.compareTo(a.inicio));
    return List.unmodifiable(lista);
  }

  @override
  Future<SolicitudVacaciones> solicitarVacaciones({
    required DateTime inicio,
    required DateTime fin,
    String? nota,
  }) async {
    await Future<void>.delayed(mockLatency);
    final dias = calcularDiasSolicitados(inicio, fin);
    final saldo = _saldo();
    if (dias <= 0) {
      throw const AppException('Revisa las fechas de tu solicitud.');
    }
    if (dias > saldo.maxSolicitable) {
      throw AppException(
        'No puedes solicitar más de ${saldo.maxSolicitable} días disponibles. '
        'Ajusta las fechas para continuar.',
      );
    }
    final solicitud = SolicitudVacaciones(
      folio: 'VAC-${_siguienteFolio++}',
      inicio: inicio,
      fin: fin,
      dias: dias,
      estado: EstadoSolicitud.pendiente,
      nota: (nota?.trim().isEmpty ?? true) ? null : nota!.trim(),
    );
    _solicitudes.add(solicitud);
    return solicitud;
  }
}
