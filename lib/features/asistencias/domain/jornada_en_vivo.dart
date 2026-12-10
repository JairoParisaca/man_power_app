import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Color de una marca en la tarjeta "Hoy" de Inicio.
enum TonoMarca {
  /// Sin marcar: conserva el estilo neutro.
  pendiente,

  /// A tiempo / registrada sin observaciones.
  bien,

  /// Entrada dentro de la tolerancia (naranja).
  tolerancia,

  /// Salida que aún falta marcar (amarillo).
  falta,

  /// Entrada fuera de tolerancia o salida sin completar la jornada.
  mal,
}

/// Minutos después de la entrada esperada que aún no cuentan como atraso
/// (07:30 → hasta 07:45).
const toleranciaEntradaMin = 15;

/// Jornada mínima cuando no se conocen los minutos exigibles del día.
const jornadaPorDefectoMin = 8 * 60;

int minutoDelDia(DateTime d) => d.hour * 60 + d.minute;

int? minutoDeHora(TimeOfDay? t) => t == null ? null : t.hour * 60 + t.minute;

/// Minutos trabajados con las marcas del día en orden (minuto del día;
/// `null` = sin marcar), tomadas por pares entrada → salida. Si la última
/// marca abre un par y se da [ahora], ese tramo cuenta hasta [ahora].
int minutosTrabajados(List<int?> marcas, {int? ahora}) {
  final ultima = marcas.lastIndexWhere((m) => m != null);
  var total = 0;
  for (var i = 0; i < marcas.length; i += 2) {
    final entrada = marcas[i];
    if (entrada == null) continue;
    final salida = i + 1 < marcas.length ? marcas[i + 1] : null;
    if (salida != null) {
      total += math.max(0, salida - entrada);
    } else if (ahora != null && i == ultima) {
      total += math.max(0, ahora - entrada);
    }
  }
  return total;
}

/// Tono de cada marca por posición (entrada, salida a almorzar, regreso…,
/// salida). [esperadas] es la hora prevista de cada posición (minuto del
/// día) y [ahora] la hora actual.
///
/// * Entrada: verde a tiempo, naranja dentro de [toleranciaEntradaMin],
///   roja después.
/// * Almuerzo: verde al marcarse. Sin marcar, roja cuando ya pasó su
///   horario (la salida a almorzar al terminar la pausa; el regreso tras la
///   misma tolerancia).
/// * Salida: roja si no se completan [minutosRequeridos], verde si sí;
///   amarilla mientras falte, si la jornada ya empezó.
List<TonoMarca> tonosDeMarcas(
  List<int?> marcas, {
  List<int?> esperadas = const [],
  int? ahora,
  int minutosRequeridos = jornadaPorDefectoMin,
}) {
  final ultima = marcas.length - 1;
  final empezo = marcas.any((m) => m != null);
  int? esperada(int i) => i < esperadas.length ? esperadas[i] : null;

  TonoMarca intermedia(int i) {
    // Salida a almorzar (impar): vence al terminar la pausa (la hora del
    // regreso). Regreso (par): vence tras la tolerancia.
    final vence = i.isOdd
        ? esperada(i + 1)
        : (esperada(i) == null ? null : esperada(i)! + toleranciaEntradaMin);
    if (ahora != null && vence != null && ahora > vence) return TonoMarca.mal;
    return TonoMarca.pendiente;
  }

  return [
    for (final (i, m) in marcas.indexed)
      if (i == 0)
        m == null ? TonoMarca.pendiente : _tonoEntrada(m, esperada(0))
      else if (i == ultima && i.isOdd)
        m == null
            ? (empezo ? TonoMarca.falta : TonoMarca.pendiente)
            : minutosTrabajados(marcas) < minutosRequeridos
            ? TonoMarca.mal
            : TonoMarca.bien
      else if (m == null)
        intermedia(i)
      else
        TonoMarca.bien,
  ];
}

TonoMarca _tonoEntrada(int marca, int? esperada) {
  if (esperada == null || marca <= esperada) return TonoMarca.bien;
  return marca - esperada <= toleranciaEntradaMin
      ? TonoMarca.tolerancia
      : TonoMarca.mal;
}

/// `4h 05m`: horas y minutos, siempre con dos dígitos en los minutos.
String horasMinutos(int minutos) =>
    '${minutos ~/ 60}h ${(minutos % 60).toString().padLeft(2, '0')}m';
