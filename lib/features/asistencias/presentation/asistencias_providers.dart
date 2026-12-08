import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../data/mock_asistencias_repository.dart';
import '../domain/asistencia.dart';
import '../domain/asistencias_repository.dart';

final asistenciasRepositoryProvider = Provider<AsistenciasRepository>((ref) {
  if (ref.watch(appConfigProvider).useMockData) {
    return MockAsistenciasRepository();
  }
  apiNoImplementada(
    'AsistenciasRepository',
  ); // TODO(api): return ApiAsistenciasRepository(...)
});

final historialAsistenciasProvider = FutureProvider<List<RegistroAsistencia>>(
  (ref) => ref.watch(asistenciasRepositoryProvider).obtenerHistorial(),
);

final resumenAsistenciasProvider = FutureProvider<ResumenAsistencias>(
  (ref) => ref.watch(asistenciasRepositoryProvider).obtenerResumenMensual(),
);

/// Controla la jornada de hoy y el botón de checado.
class JornadaHoyController extends AsyncNotifier<JornadaHoy> {
  AsistenciasRepository get _repo => ref.read(asistenciasRepositoryProvider);

  @override
  Future<JornadaHoy> build() => _repo.obtenerJornadaHoy();

  /// Registra la siguiente marca con la hora actual; si la jornada ya está
  /// completa, la reinicia (comportamiento de la demo).
  Future<void> checar({TimeOfDay? hora}) async {
    final actual = state.value;
    if (actual == null) return;
    final siguiente = actual.siguienteMarca;
    state = await AsyncValue.guard(
      () => siguiente == null
          ? _repo.reiniciarJornada()
          : _repo.registrarMarca(siguiente, hora ?? TimeOfDay.now()),
    );
  }
}

final jornadaHoyProvider =
    AsyncNotifierProvider<JornadaHoyController, JornadaHoy>(
      JornadaHoyController.new,
    );
