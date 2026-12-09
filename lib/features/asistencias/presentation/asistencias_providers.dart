import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/network_providers.dart';
import '../../../core/utils/business_day.dart';
import '../data/api_asistencias_repository.dart';
import '../domain/asistencia.dart';
import '../domain/asistencias_repository.dart';

final asistenciasRepositoryProvider = Provider<AsistenciasRepository>(
  (ref) => ApiAsistenciasRepository(ref.watch(apiClientProvider)),
);

/// Reporte de cualquier periodo. Vive mientras alguna pantalla lo use y
/// pertenece al inicio de sesión vigente (ver [sesionIdProvider]).
final reporteAsistenciasProvider = FutureProvider.autoDispose
    .family<ReporteAsistencias, PeriodoAsistencia>((ref, periodo) {
      ref.watch(sesionIdProvider);
      return ref.watch(asistenciasRepositoryProvider).obtenerReporte(periodo);
    });

/// Periodo de la pantalla Asistencias: mes en curso hasta hoy.
final periodoMesActualProvider = Provider<PeriodoAsistencia>(
  (ref) => PeriodoAsistencia.mesHasta(ref.watch(businessDayProvider)),
);

/// Periodo de Inicio: últimos 14 días (incluye hoy y las recientes aunque
/// el mes recién empiece).
final periodoRecienteProvider = Provider<PeriodoAsistencia>(
  (ref) => PeriodoAsistencia.ultimosDias(ref.watch(businessDayProvider), 14),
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

final marcacionesProvider = FutureProvider.autoDispose
    .family<PaginaMarcaciones, ConsultaMarcaciones>((ref, q) {
      ref.watch(sesionIdProvider);
      return ref
          .watch(asistenciasRepositoryProvider)
          .obtenerMarcaciones(q.periodo, page: q.page);
    });

/// Marcaciones de hoy (para Inicio y Perfil).
final marcacionesHoyProvider = FutureProvider.autoDispose<PaginaMarcaciones>((
  ref,
) {
  final hoy = ref.watch(businessDayProvider);
  return ref.watch(
    marcacionesProvider(ConsultaMarcaciones(PeriodoAsistencia(hoy, hoy), 1))
        .future,
  );
});

/// Jornada de hoy dentro del reporte reciente (`null` si aún no figura).
final jornadaHoyProvider = FutureProvider.autoDispose<DiaAsistencia?>((
  ref,
) async {
  final reporte = await ref.watch(
    reporteAsistenciasProvider(ref.watch(periodoRecienteProvider)).future,
  );
  return reporte.dia(ref.watch(businessDayProvider));
});

/// Vuelve a pedir las consultas de asistencia en uso. Como son autoDispose,
/// solo existen (y se recargan) las que alguna pantalla está mostrando.
void refrescarAsistencias(WidgetRef ref) {
  ref.read(businessDayProvider.notifier).check();
  ref.invalidate(reporteAsistenciasProvider);
  ref.invalidate(marcacionesProvider);
}

/// Tramos de referencia del horario: los de hoy o, si la API aún no los
/// calculó, los del último día que los tenga (sirven para el almuerzo, las
/// marcas esperadas y los recordatorios).
final tramosReferenciaProvider = FutureProvider.autoDispose<List<TramoJornada>>(
  (ref) async {
    final reporte = await ref.watch(
      reporteAsistenciasProvider(ref.watch(periodoRecienteProvider)).future,
    );
    for (final d in reporte.diasRecientes) {
      if (d.tramos.isNotEmpty) return d.tramos;
    }
    return const [];
  },
);
