import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/cambios_solicitudes.dart';

/// Lo que la app sabe de las solicitudes de una cuenta: el último estado
/// visto de cada una y los cambios recientes (para su aviso).
class RegistroVacaciones {
  const RegistroVacaciones({required this.conocidos, required this.eventos});

  static const vacio = RegistroVacaciones(conocidos: null, eventos: []);

  /// `null` = todavía no hay punto de partida.
  final Map<String, String>? conocidos;
  final List<EventoSolicitud> eventos;
}

/// Guarda [RegistroVacaciones] por cuenta en UNA sola clave: el estado
/// conocido y los eventos se escriben juntos, así nunca queda uno sin el
/// otro (un cambio no se pierde ni se duplica si la app se cierra).
class EventosVacacionesStore {
  EventosVacacionesStore(this._prefs);

  final SharedPreferences _prefs;

  static const _schema = 1;

  /// Eventos que se conservan (para la bandeja).
  static const retencion = Duration(days: 30);
  static const maxEventos = 20;

  static String clave(int cuentaId) => 'vacaciones-registro-v1-$cuentaId';

  /// Clave anterior (solo estados conocidos): se migra una vez.
  static String claveAnterior(int cuentaId) =>
      'vacaciones-estados-conocidos-$cuentaId';

  RegistroVacaciones leer(int cuentaId) {
    final crudo = _prefs.getString(clave(cuentaId));
    if (crudo == null) {
      final anterior = _prefs.getString(claveAnterior(cuentaId));
      if (anterior == null) return RegistroVacaciones.vacio;
      try {
        return RegistroVacaciones(
          conocidos: (jsonDecode(anterior) as Map<String, dynamic>)
              .cast<String, String>(),
          eventos: const [],
        );
      } on Object {
        return RegistroVacaciones.vacio;
      }
    }
    try {
      final j = jsonDecode(crudo) as Map<String, dynamic>;
      if (j['schema'] != _schema) return RegistroVacaciones.vacio;
      return RegistroVacaciones(
        conocidos: (j['conocidos'] as Map<String, dynamic>?)
            ?.cast<String, String>(),
        eventos: [
          for (final e in (j['eventos'] as List<dynamic>? ?? const []))
            EventoSolicitud.fromJson(e as Map<String, dynamic>),
        ],
      );
    } on Object {
      return RegistroVacaciones.vacio;
    }
  }

  /// Escribe el registro (recortando eventos viejos) y retira la clave
  /// anterior. La copia en memoria queda al día en el acto.
  RegistroVacaciones guardar(
    int cuentaId,
    RegistroVacaciones registro, {
    required DateTime ahora,
  }) {
    final limite = ahora.subtract(retencion);
    final eventos =
        registro.eventos.where((e) => e.detectado.isAfter(limite)).toList()
          ..sort((a, b) => b.detectado.compareTo(a.detectado));
    final recortado = RegistroVacaciones(
      conocidos: registro.conocidos,
      eventos: eventos.take(maxEventos).toList(),
    );
    _prefs.setString(
      clave(cuentaId),
      jsonEncode({
        'schema': _schema,
        'conocidos': recortado.conocidos,
        'eventos': [for (final e in recortado.eventos) e.toJson()],
      }),
    );
    if (_prefs.containsKey(claveAnterior(cuentaId))) {
      _prefs.remove(claveAnterior(cuentaId));
    }
    return recortado;
  }
}
