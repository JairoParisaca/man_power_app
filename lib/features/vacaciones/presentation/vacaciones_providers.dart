import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_providers.dart';
import '../data/api_vacaciones_repository.dart';
import '../domain/vacaciones.dart';
import '../domain/vacaciones_repository.dart';

final vacacionesRepositoryProvider = Provider<VacacionesRepository>(
  (ref) => ApiVacacionesRepository(ref.watch(apiClientProvider)),
);

@immutable
class VacacionesState {
  const VacacionesState({required this.cuenta, required this.solicitudes});

  /// `null` si el empleado no tiene cuenta activa de vacaciones.
  final CuentaVacaciones? cuenta;

  /// ID descendente (la más reciente primero).
  final List<SolicitudVacaciones> solicitudes;

  SaldoVacaciones? get saldo => cuenta == null
      ? null
      : SaldoVacaciones(
          cuenta: cuenta!,
          pendientes: solicitudes
              .where((s) => s.estado == EstadoSolicitud.pendiente)
              .fold(0, (t, s) => t + s.diasComprometidos),
        );

  SolicitudVacaciones? get ultimaSolicitud =>
      solicitudes.isEmpty ? null : solicitudes.first;

  /// Departamento según la solicitud más reciente que lo informe.
  String? get departamento {
    for (final s in solicitudes) {
      if (s.departamento != null) return s.departamento;
    }
    return null;
  }

  SolicitudVacaciones? porId(int id) {
    for (final s in solicitudes) {
      if (s.id == id) return s;
    }
    return null;
  }
}

class VacacionesController extends AsyncNotifier<VacacionesState> {
  VacacionesRepository get _repo => ref.read(vacacionesRepositoryProvider);

  @override
  Future<VacacionesState> build() async {
    final (
      cuenta,
      solicitudes,
    ) = await (_repo.obtenerCuenta(), _repo.obtenerSolicitudes()).wait
        .onError<ParallelWaitError>((e, _) {
          // Se propaga el primer error real (no el envoltorio).
          throw (e.errors.$1 ?? e.errors.$2)!.error;
        });
    return VacacionesState(cuenta: cuenta, solicitudes: solicitudes);
  }

  Future<T> _yRefrescar<T>(Future<T> Function() accion) async {
    final resultado = await accion();
    ref.invalidateSelf();
    try {
      await future;
    } on Object {
      // La operación sí se guardó; la recarga fallida se ve en la pantalla.
    }
    return resultado;
  }

  Future<SolicitudVacaciones> solicitarVacaciones({
    required List<DiaSolicitud> dias,
    String? motivo,
  }) =>
      _yRefrescar(() => _repo.solicitarVacaciones(dias: dias, motivo: motivo));

  Future<SolicitudVacaciones> editarSolicitud(
    int id, {
    required List<DiaSolicitud> dias,
    String? motivo,
  }) =>
      _yRefrescar(() => _repo.editarSolicitud(id, dias: dias, motivo: motivo));

  Future<SolicitudVacaciones> anularSolicitud(
    int id, {
    required String motivo,
  }) => _yRefrescar(() => _repo.anularSolicitud(id, motivo: motivo));

  Future<SolicitudVacaciones> reprogramarSolicitud(
    int id, {
    required List<DiaSolicitud> dias,
    required String motivo,
  }) => _yRefrescar(
    () => _repo.reprogramarSolicitud(id, dias: dias, motivo: motivo),
  );
}

final vacacionesProvider =
    AsyncNotifierProvider<VacacionesController, VacacionesState>(
      VacacionesController.new,
    );
