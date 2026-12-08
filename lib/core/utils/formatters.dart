import 'package:flutter/material.dart';

/// Formatos de fecha/hora en español neutro, según la guía de contenido:
/// `14 dic 2026`, `08:58 a.m.`, `Lun 7 dic`, `Viernes 4 dic`.
abstract final class Fmt {
  static const _monthsShort = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];
  static const _monthsLong = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];
  static const _weekdaysShort = [
    'Lun',
    'Mar',
    'Mié',
    'Jue',
    'Vie',
    'Sáb',
    'Dom',
  ];
  static const _weekdaysLong = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  /// `16 oct 2026`
  static String date(DateTime d) =>
      '${d.day} ${_monthsShort[d.month - 1]} ${d.year}';

  /// `Lun 7 dic`
  static String shortDay(DateTime d) =>
      '${_weekdaysShort[d.weekday - 1]} ${d.day} ${_monthsShort[d.month - 1]}';

  /// `Viernes 4 dic`
  static String longDay(DateTime d) =>
      '${_weekdaysLong[d.weekday - 1]} ${d.day} ${_monthsShort[d.month - 1]}';

  /// `Diciembre 2026`
  static String monthYear(DateTime d) =>
      '${_monthsLong[d.month - 1]} ${d.year}';

  /// `28/12/2026` (para los selectores de fecha).
  static String numericDate(DateTime d) =>
      '${_two(d.day)}/${_two(d.month)}/${d.year}';

  /// `16 oct 2026` o `10 – 11 jul 2026` o `28 dic – 2 ene 2027`.
  static String dateRange(DateTime start, DateTime end) {
    if (DateUtils.isSameDay(start, end)) return date(start);
    if (start.year == end.year && start.month == end.month) {
      return '${start.day} – ${end.day} ${_monthsShort[end.month - 1]} ${end.year}';
    }
    if (start.year == end.year) {
      return '${start.day} ${_monthsShort[start.month - 1]} – ${date(end)}';
    }
    return '${date(start)} – ${date(end)}';
  }

  /// `07:28` (24 h) o `--:--` si no hay marca.
  static String time(TimeOfDay? t) =>
      t == null ? '--:--' : '${_two(t.hour)}:${_two(t.minute)}';

  /// `07:29 a.m.`
  static String time12(TimeOfDay t) {
    final h = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    return '${_two(h)}:${_two(t.minute)} ${t.period == DayPeriod.am ? 'a.m.' : 'p.m.'}';
  }

  /// `07:30 – 16:30`
  static String timeRange(TimeOfDay a, TimeOfDay b, {String sep = ' – '}) =>
      '${time(a)}$sep${time(b)}';

  /// `1 día` / `3 días`
  static String days(int n) => n == 1 ? '1 día' : '$n días';

  static String _two(int n) => n.toString().padLeft(2, '0');
}
