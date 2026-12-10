import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/notifications/local_notifications.dart';
import '../../../core/storage/preferences.dart';
import '../../../core/utils/formatters.dart';
import '../../asistencias/domain/asistencia.dart';
import '../../asistencias/presentation/asistencias_providers.dart';
import '../../asistencias/presentation/widgets/tramos_del_dia.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../vacaciones/domain/vacaciones.dart';
import '../../vacaciones/presentation/vacaciones_providers.dart';
import '../domain/recordatorios.dart';
import 'perfil_providers.dart';

/// Días con recordatorios de jornada: lunes a viernes.
const _diasLaborables = [
  DateTime.monday,
  DateTime.tuesday,
  DateTime.wednesday,
  DateTime.thursday,
  DateTime.friday,
];

/// IDs de notificación: entrada 1001–1005, almuerzo 1101–1105 (por día) y
/// cambios de vacaciones 20000 + id de la solicitud.
int _idEntrada(int dia) => 1000 + dia;
int _idAlmuerzo(int dia) => 1100 + dia;
int _idVacaciones(int solicitudId) => 20000 + solicitudId % 100000;

/// Minutos de anticipación del aviso de entrada.
const avisoEntradaAntes = Duration(minutes: 5);

/// Hora del aviso de entrada: 5 minutos antes del primer tramo.
TimeOfDay? horaAvisoEntrada(List<TramoJornada> tramos, TimeOfDay? entrada) {
  final inicio = tramos.isNotEmpty ? tramos.first.inicioEsperado : entrada;
  if (inicio == null) return null;
  return TimeOfDay.fromDateTime(
    DateTime(
      2000,
      1,
      1,
      inicio.hour,
      inicio.minute,
    ).subtract(avisoEntradaAntes),
  );
}

/// Cancela todos los recordatorios de jornada (p. ej. al cerrar sesión).
Future<void> cancelarRecordatorios(LocalNotifications n) async {
  for (final d in _diasLaborables) {
    await n.cancelar(_idEntrada(d));
    await n.cancelar(_idAlmuerzo(d));
  }
}

/// Mantiene programadas las notificaciones según las preferencias de
/// Recordatorios y el horario del empleado, y avisa de cambios en sus
/// solicitudes. Se activa desde el shell principal (solo con sesión).
final recordatoriosSyncProvider = Provider.autoDispose<void>((ref) {
  final notificaciones = ref.watch(localNotificationsProvider);
  final usuarioId = ref.watch(
    authControllerProvider.select((s) => s.value?.id),
  );
  if (usuarioId == null) return;

  // Los avisos de vacaciones no dependen de que cargue Asistencias.
  ref.listen(vacacionesProvider, (_, next) {
    final estado = next.value;
    if (estado == null) return;
    unawaited(
      _avisarCambiosVacaciones(
        ref,
        notificaciones,
        estado.solicitudes,
        usuarioId: usuarioId,
        avisar:
            ref.read(recordatoriosProvider).value?.estadoVacaciones ?? false,
      ),
    );
  }, fireImmediately: true);

  final preferencias = ref.watch(recordatoriosProvider).value;
  final tramos = ref.watch(tramosReferenciaProvider).value;
  // Al conceder "Alarmas y recordatorios" se reprograman como exactos.
  ref.watch(avisosExactosProvider.select((v) => v.value));
  if (preferencias == null || tramos == null) return;
  unawaited(_programarJornada(notificaciones, preferencias, tramos));
});

Future<void> _programarJornada(
  LocalNotifications n,
  Recordatorios r,
  List<TramoJornada> tramos,
) async {
  final entrada = r.entradaManana ? horaAvisoEntrada(tramos, null) : null;
  final pausa = r.almuerzo ? pausaEntreTramos(tramos) : null;
  if (entrada != null || pausa != null || r.estadoVacaciones) {
    await n.pedirPermiso();
  }

  for (final d in _diasLaborables) {
    if (entrada == null) {
      await n.cancelar(_idEntrada(d));
    } else {
      await n.programarSemanal(
        id: _idEntrada(d),
        diaSemana: d,
        hora: entrada,
        titulo: 'Tu jornada empieza en 5 minutos',
        cuerpo:
            'Entrada ${Fmt.time(tramos.first.inicioEsperado)}. '
            'Recuerda marcar en el biométrico.',
      );
    }
    if (pausa == null) {
      await n.cancelar(_idAlmuerzo(d));
    } else {
      await n.programarSemanal(
        id: _idAlmuerzo(d),
        diaSemana: d,
        hora: pausa.$1,
        titulo: 'Hora de almuerzo',
        cuerpo:
            'Almuerzo ${Fmt.timeRange(pausa.$1, pausa.$2)}. '
            'Marca tu salida y tu regreso.',
      );
    }
  }
}

/// Estados conocidos por usuario: otra cuenta en el mismo teléfono no
/// hereda ni pisa el historial de avisos.
String _claveEstados(int usuarioId) =>
    'vacaciones-estados-conocidos-$usuarioId';

/// Compara el estado de cada solicitud con el último conocido y avisa de los
/// cambios (p. ej. PENDIENTE → APROBADA). La primera vez solo los guarda.
Future<void> _avisarCambiosVacaciones(
  Ref ref,
  LocalNotifications n,
  List<SolicitudVacaciones> solicitudes, {
  required int usuarioId,
  required bool avisar,
}) async {
  final prefs = ref.read(sharedPreferencesProvider);
  final guardado = prefs.getString(_claveEstados(usuarioId));
  final conocidos = guardado == null
      ? null
      : (jsonDecode(guardado) as Map<String, dynamic>).cast<String, String>();
  final actuales = {for (final s in solicitudes) '${s.id}': s.estado.codigo};

  if (avisar && conocidos != null) {
    for (final s in solicitudes) {
      final antes = conocidos['${s.id}'];
      if (antes == null || antes == s.estado.codigo) continue;
      await n.mostrar(
        id: _idVacaciones(s.id),
        titulo:
            'Solicitud ${s.folioVisible} ${s.estado.etiqueta.toLowerCase()}',
        cuerpo:
            '${Fmt.dateRange(s.fechaDesde, s.fechaHasta)} · '
            '${Fmt.dias(s.cantidadDias)}'
            '${s.resueltoPor == null ? '' : ' · ${s.resueltoPor}'}',
      );
    }
  }
  await prefs.setString(_claveEstados(usuarioId), jsonEncode(actuales));
}
