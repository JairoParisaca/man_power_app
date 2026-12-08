import 'package:flutter/material.dart';

/// Tipos de marca de una jornada partida, en orden.
enum TipoMarca {
  entradaManana('Ent. mañ', 'entrada mañana'),
  salidaAlmuerzo('Sal. alm', 'salida almuerzo'),
  entradaTarde('Ent. tar', 'entrada tarde'),
  salidaTarde('Sal. tar', 'salida tarde');

  const TipoMarca(this.abreviatura, this.descripcion);

  /// Etiqueta corta para la tira de 4 marcas.
  final String abreviatura;

  /// Texto para acciones: "Checar entrada mañana".
  final String descripcion;
}

enum EstadoAsistencia { aTiempo, retardo, falta }

/// Registro de asistencia de un día (4 marcas).
@immutable
class RegistroAsistencia {
  const RegistroAsistencia({
    required this.fecha,
    required this.marcas,
    required this.estado,
    this.marcasConRetardo = const {},
  });

  final DateTime fecha;

  /// Hora por cada [TipoMarca]; `null` si aún no se registró.
  final Map<TipoMarca, TimeOfDay?> marcas;
  final EstadoAsistencia estado;

  /// Marcas que provocaron el retardo (se resaltan en color de error).
  final Set<TipoMarca> marcasConRetardo;

  TimeOfDay? marca(TipoMarca tipo) => marcas[tipo];
}

/// Totales del mes para el resumen.
@immutable
class ResumenAsistencias {
  const ResumenAsistencias({
    required this.mes,
    required this.aTiempo,
    required this.retardos,
    required this.faltas,
  });

  final DateTime mes;
  final int aTiempo;
  final int retardos;
  final int faltas;
}

/// Estado de la jornada de hoy.
@immutable
class JornadaHoy {
  const JornadaHoy({required this.fecha, this.marcas = const {}});

  final DateTime fecha;
  final Map<TipoMarca, TimeOfDay> marcas;

  /// Siguiente marca pendiente, o `null` si la jornada está completa.
  TipoMarca? get siguienteMarca {
    for (final t in TipoMarca.values) {
      if (!marcas.containsKey(t)) return t;
    }
    return null;
  }

  bool get completada => siguienteMarca == null;

  JornadaHoy conMarca(TipoMarca tipo, TimeOfDay hora) =>
      JornadaHoy(fecha: fecha, marcas: {...marcas, tipo: hora});
}
