import 'package:flutter/material.dart';

/// Horario laboral del empleado (jornada partida con almuerzo).
@immutable
class Jornada {
  const Jornada({
    required this.entrada,
    required this.salida,
    required this.inicioAlmuerzo,
    required this.finAlmuerzo,
  });

  final TimeOfDay entrada;
  final TimeOfDay salida;
  final TimeOfDay inicioAlmuerzo;
  final TimeOfDay finAlmuerzo;
}

/// Empleado autenticado.
@immutable
class Empleado {
  const Empleado({
    required this.codigo,
    required this.usuario,
    required this.nombre,
    required this.apellido,
    required this.area,
    required this.sede,
    required this.correo,
    required this.jornada,
  });

  final String codigo;
  final String usuario;
  final String nombre;
  final String apellido;
  final String area;
  final String sede;
  final String correo;
  final Jornada jornada;

  String get nombreCompleto => '$nombre $apellido';

  String get iniciales =>
      '${nombre.isEmpty ? '' : nombre[0]}${apellido.isEmpty ? '' : apellido[0]}'
          .toUpperCase();

  /// `#1042`
  String get codigoVisible => '#$codigo';
}
