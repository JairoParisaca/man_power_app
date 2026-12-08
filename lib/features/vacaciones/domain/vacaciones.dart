import 'package:flutter/material.dart';

enum EstadoSolicitud { pendiente, aprobada, rechazada, cancelada }

/// Solicitud de vacaciones del empleado.
@immutable
class SolicitudVacaciones {
  const SolicitudVacaciones({
    required this.folio,
    required this.inicio,
    required this.fin,
    required this.dias,
    required this.estado,
    this.nota,
    this.diasHabiles = false,
  });

  /// `VAC-189`
  final String folio;
  final DateTime inicio;
  final DateTime fin;
  final int dias;
  final EstadoSolicitud estado;
  final String? nota;

  /// Si el conteo de días es en días hábiles (solo cambia el texto).
  final bool diasHabiles;

  String get folioVisible => '#$folio';

  /// Días que descuenta del saldo (las canceladas/rechazadas no cuentan).
  bool get descuentaSaldo =>
      estado == EstadoSolicitud.aprobada || estado == EstadoSolicitud.pendiente;
}

/// Saldo anual de vacaciones.
@immutable
class SaldoVacaciones {
  const SaldoVacaciones({
    required this.periodo,
    required this.asignados,
    required this.usados,
    required this.reservados,
    required this.maxPorSolicitud,
  });

  final int periodo;

  /// Días asignados en el año.
  final int asignados;

  /// Días ya gozados/aprobados.
  final int usados;

  /// Días en solicitudes pendientes de aprobación.
  final int reservados;

  /// Máximo de días que se pueden pedir en una sola solicitud.
  final int maxPorSolicitud;

  int get disponibles => (asignados - usados - reservados).clamp(0, asignados);

  /// Días pedidos en el año (usados + pendientes).
  int get pedidos => usados + reservados;

  double get porcentajeDisponible =>
      asignados == 0 ? 0 : disponibles / asignados;

  /// Máximo que se puede pedir ahora mismo.
  int get maxSolicitable =>
      disponibles < maxPorSolicitud ? disponibles : maxPorSolicitud;
}

/// Días naturales entre [inicio] y [fin], ambos incluidos.
int calcularDiasSolicitados(DateTime inicio, DateTime fin) {
  final a = DateUtils.dateOnly(inicio);
  final b = DateUtils.dateOnly(fin);
  if (b.isBefore(a)) return 0;
  return DateUtils.dateOnly(b).difference(a).inDays + 1;
}
