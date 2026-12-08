import 'package:flutter/material.dart';

import 'asistencia.dart';

abstract interface class AsistenciasRepository {
  Future<JornadaHoy> obtenerJornadaHoy();

  /// Registra la siguiente marca de hoy y devuelve la jornada actualizada.
  Future<JornadaHoy> registrarMarca(TipoMarca tipo, TimeOfDay hora);

  /// Reinicia la jornada (solo para la demo con datos mock).
  Future<JornadaHoy> reiniciarJornada();

  Future<List<RegistroAsistencia>> obtenerHistorial();

  Future<ResumenAsistencias> obtenerResumenMensual();
}
