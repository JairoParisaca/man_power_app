/// Días hábiles: la app no muestra ni cuenta sábados ni domingos.
extension DiasHabiles on DateTime {
  bool get esFinDeSemana =>
      weekday == DateTime.saturday || weekday == DateTime.sunday;

  bool get esHabil => !esFinDeSemana;

  /// Este mismo día si es hábil; si no, el lunes siguiente.
  DateTime get habilSiguiente {
    var d = DateTime(year, month, day);
    while (d.esFinDeSemana) {
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return d;
  }

  /// Suma [n] días hábiles (saltando fines de semana).
  DateTime sumarHabiles(int n) {
    var d = DateTime(year, month, day);
    var faltan = n;
    while (faltan > 0) {
      d = DateTime(d.year, d.month, d.day + 1);
      if (d.esHabil) faltan--;
    }
    return d;
  }
}
