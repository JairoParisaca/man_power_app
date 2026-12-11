import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Lo que el usuario hizo con cada aviso, guardado por cuenta en el teléfono.
///
/// Formato (`schema: 1`):
/// `{"schema":1,"avisos":{"<id>":{"h":true,"l":false,"d":false,"t":<ms>}}}`
/// donde `t` es la última vez que se tocó el registro. Los registros sin
/// tocar en [retencion] se borran al leer.
class AvisosStore {
  AvisosStore(this._prefs);

  final SharedPreferences _prefs;

  static const retencion = Duration(days: 90);
  static const _schema = 1;

  static String clave(int cuentaId) => 'avisos-estados-v1-$cuentaId';

  /// Registros vigentes de la cuenta. Un formato desconocido o dañado se
  /// ignora (se empieza de cero sin romper la app).
  Map<String, RegistroAviso> leer(int cuentaId, {required DateTime ahora}) {
    final crudo = _prefs.getString(clave(cuentaId));
    if (crudo == null) return const {};
    try {
      final json = jsonDecode(crudo) as Map<String, dynamic>;
      if (json['schema'] != _schema) return const {};
      final avisos = (json['avisos'] as Map<String, dynamic>?) ?? const {};
      final limite = ahora.subtract(retencion);
      return {
        for (final MapEntry(:key, :value) in avisos.entries)
          if (RegistroAviso.fromJson(value as Map<String, dynamic>) case final r
              when r.tocado.isAfter(limite))
            key: r,
      };
    } on Object {
      return const {};
    }
  }

  /// Escribe todo el registro de la cuenta de una vez. SharedPreferences
  /// actualiza su copia en memoria al instante: una lectura posterior ya ve
  /// el cambio aunque el disco termine después.
  Future<void> guardar(int cuentaId, Map<String, RegistroAviso> registros) =>
      _prefs.setString(
        clave(cuentaId),
        jsonEncode({
          'schema': _schema,
          'avisos': {
            for (final MapEntry(:key, :value) in registros.entries)
              key: value.toJson(),
          },
        }),
      );
}

/// Estado guardado de un aviso.
class RegistroAviso {
  const RegistroAviso({
    required this.hablado,
    required this.leido,
    required this.descartado,
    required this.tocado,
  });

  factory RegistroAviso.fromJson(Map<String, dynamic> j) => RegistroAviso(
    hablado: j['h'] == true,
    leido: j['l'] == true,
    descartado: j['d'] == true,
    tocado: DateTime.fromMillisecondsSinceEpoch((j['t'] as num?)?.toInt() ?? 0),
  );

  final bool hablado;
  final bool leido;
  final bool descartado;
  final DateTime tocado;

  Map<String, Object> toJson() => {
    'h': hablado,
    'l': leido,
    'd': descartado,
    't': tocado.millisecondsSinceEpoch,
  };
}
