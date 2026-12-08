import 'package:flutter/material.dart';

import '../../../shared/data/mock_empleado.dart';
import '../domain/asistencia.dart';
import '../domain/asistencias_repository.dart';

/// Datos de asistencia simulados (diciembre 2026).
class MockAsistenciasRepository implements AsistenciasRepository {
  MockAsistenciasRepository({DateTime? hoy})
    : _hoy = DateUtils.dateOnly(hoy ?? DateTime.now());

  final DateTime _hoy;
  late JornadaHoy _jornada = JornadaHoy(fecha: _hoy);

  static TimeOfDay _t(int h, int m) => TimeOfDay(hour: h, minute: m);

  static RegistroAsistencia _registro(
    DateTime fecha,
    List<TimeOfDay> horas, {
    EstadoAsistencia estado = EstadoAsistencia.aTiempo,
    Set<TipoMarca> retardo = const {},
  }) => RegistroAsistencia(
    fecha: fecha,
    estado: estado,
    marcasConRetardo: retardo,
    marcas: {
      for (var i = 0; i < TipoMarca.values.length; i++)
        TipoMarca.values[i]: horas[i],
    },
  );

  late final List<RegistroAsistencia> _historial = [
    _registro(DateTime(2026, 12, 4), [
      _t(7, 28),
      _t(12, 2),
      _t(13, 0),
      _t(16, 34),
    ]),
    _registro(DateTime(2026, 12, 3), [
      _t(7, 30),
      _t(12, 0),
      _t(12, 59),
      _t(16, 31),
    ]),
    _registro(
      DateTime(2026, 12, 2),
      [_t(7, 46), _t(12, 4), _t(13, 2), _t(16, 38)],
      estado: EstadoAsistencia.retardo,
      retardo: {TipoMarca.entradaManana},
    ),
    _registro(DateTime(2026, 12, 1), [
      _t(7, 25),
      _t(12, 1),
      _t(13, 0),
      _t(16, 30),
    ]),
    _registro(DateTime(2026, 11, 30), [
      _t(7, 29),
      _t(12, 3),
      _t(13, 1),
      _t(16, 32),
    ]),
  ];

  @override
  Future<JornadaHoy> obtenerJornadaHoy() async {
    await Future<void>.delayed(mockLatency);
    return _jornada;
  }

  @override
  Future<JornadaHoy> registrarMarca(TipoMarca tipo, TimeOfDay hora) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    return _jornada = _jornada.conMarca(tipo, hora);
  }

  @override
  Future<JornadaHoy> reiniciarJornada() async {
    return _jornada = JornadaHoy(fecha: _hoy);
  }

  @override
  Future<List<RegistroAsistencia>> obtenerHistorial() async {
    await Future<void>.delayed(mockLatency);
    return List.unmodifiable(_historial);
  }

  @override
  Future<ResumenAsistencias> obtenerResumenMensual() async {
    await Future<void>.delayed(mockLatency);
    return ResumenAsistencias(mes: _hoy, aTiempo: 18, retardos: 1, faltas: 0);
  }
}
