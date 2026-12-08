import 'package:flutter/foundation.dart';

/// Preferencias de recordatorios del empleado.
@immutable
class Recordatorios {
  const Recordatorios({
    required this.entradaManana,
    required this.almuerzo,
    required this.estadoVacaciones,
  });

  final bool entradaManana;
  final bool almuerzo;
  final bool estadoVacaciones;

  Recordatorios copyWith({
    bool? entradaManana,
    bool? almuerzo,
    bool? estadoVacaciones,
  }) => Recordatorios(
    entradaManana: entradaManana ?? this.entradaManana,
    almuerzo: almuerzo ?? this.almuerzo,
    estadoVacaciones: estadoVacaciones ?? this.estadoVacaciones,
  );
}
