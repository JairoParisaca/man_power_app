import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_providers.dart';
import '../../../core/utils/business_clock.dart';
import '../data/api_asistencias_repository.dart';
import '../domain/asistencia.dart';
import '../domain/asistencias_repository.dart';

final asistenciasRepositoryProvider = Provider<AsistenciasRepository>(
  (ref) => ApiAsistenciasRepository(ref.watch(apiClientProvider)),
);

/// Reporte de cualquier periodo (se cachea por periodo).
final reporteAsistenciasProvider =
    FutureProvider.family<ReporteAsistencias, PeriodoAsistencia>(
      (ref, periodo) =>
          ref.watch(asistenciasRepositoryProvider).obtenerReporte(periodo),
    );

/// Periodo de la pantalla Asistencias: mes en curso hasta hoy.
final periodoMesActualProvider = Provider<PeriodoAsistencia>(
  (ref) => PeriodoAsistencia.mesHasta(BusinessClock.today()),
);

/// Periodo de Inicio: últimos 14 días (incluye hoy y las recientes aunque
/// el mes recién empiece).
final periodoRecienteProvider = Provider<PeriodoAsistencia>(
  (ref) => PeriodoAsistencia.ultimosDias(BusinessClock.today(), 14),
);

@immutable
class ConsultaMarcaciones {
  const ConsultaMarcaciones(this.periodo, this.page);

  final PeriodoAsistencia periodo;
  final int page;

  @override
  bool operator ==(Object other) =>
      other is ConsultaMarcaciones &&
      other.periodo == periodo &&
      other.page == page;

  @override
  int get hashCode => Object.hash(periodo, page);
}

final marcacionesProvider =
    FutureProvider.family<PaginaMarcaciones, ConsultaMarcaciones>(
      (ref, q) => ref
          .watch(asistenciasRepositoryProvider)
          .obtenerMarcaciones(q.periodo, page: q.page),
    );

/// Marcaciones de hoy (para Inicio y Perfil).
final marcacionesHoyProvider = FutureProvider<PaginaMarcaciones>((ref) {
  final hoy = BusinessClock.today();
  return ref.watch(
    marcacionesProvider(ConsultaMarcaciones(PeriodoAsistencia(hoy, hoy), 1))
        .future,
  );
});

/// Jornada de hoy dentro del reporte reciente (`null` si aún no figura).
final jornadaHoyProvider = FutureProvider<DiaAsistencia?>((ref) async {
  final reporte = await ref.watch(
    reporteAsistenciasProvider(ref.watch(periodoRecienteProvider)).future,
  );
  return reporte.dia(BusinessClock.today());
});

/// Invalida todas las consultas de asistencia (pull-to-refresh).
void refrescarAsistencias(WidgetRef ref) {
  ref.invalidate(reporteAsistenciasProvider);
  ref.invalidate(marcacionesProvider);
  ref.invalidate(marcacionesHoyProvider);
  ref.invalidate(jornadaHoyProvider);
}

/// Tramos de referencia del horario: los de hoy o, si la API aún no los
/// calculó, los del último día que los tenga (sirven para el almuerzo, las
/// marcas esperadas y los recordatorios).
final tramosReferenciaProvider = FutureProvider<List<TramoJornada>>((
  ref,
) async {
  final reporte = await ref.watch(
    reporteAsistenciasProvider(ref.watch(periodoRecienteProvider)).future,
  );
  for (final d in reporte.diasRecientes) {
    if (d.tramos.isNotEmpty) return d.tramos;
  }
  return const [];
});
