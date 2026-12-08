import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../data/mock_vacaciones_repository.dart';
import '../domain/vacaciones.dart';
import '../domain/vacaciones_repository.dart';

final vacacionesRepositoryProvider = Provider<VacacionesRepository>((ref) {
  if (ref.watch(appConfigProvider).useMockData) {
    return MockVacacionesRepository();
  }
  apiNoImplementada(
    'VacacionesRepository',
  ); // TODO(api): return ApiVacacionesRepository(...)
});

@immutable
class VacacionesState {
  const VacacionesState({required this.saldo, required this.solicitudes});

  final SaldoVacaciones saldo;
  final List<SolicitudVacaciones> solicitudes;

  /// Solicitud más reciente (para el resumen de Inicio).
  SolicitudVacaciones? get ultimaSolicitud =>
      solicitudes.isEmpty ? null : solicitudes.first;
}

class VacacionesController extends AsyncNotifier<VacacionesState> {
  VacacionesRepository get _repo => ref.read(vacacionesRepositoryProvider);

  @override
  Future<VacacionesState> build() async {
    final (saldo, solicitudes) = await (
      _repo.obtenerSaldo(),
      _repo.obtenerSolicitudes(),
    ).wait;
    return VacacionesState(saldo: saldo, solicitudes: solicitudes);
  }

  /// Envía una solicitud y refresca saldo y lista. Lanza `AppException` si
  /// no es válida.
  Future<SolicitudVacaciones> solicitarVacaciones({
    required DateTime inicio,
    required DateTime fin,
    String? nota,
  }) async {
    final solicitud = await _repo.solicitarVacaciones(
      inicio: inicio,
      fin: fin,
      nota: nota,
    );
    ref.invalidateSelf();
    await future;
    return solicitud;
  }
}

final vacacionesProvider =
    AsyncNotifierProvider<VacacionesController, VacacionesState>(
      VacacionesController.new,
    );
