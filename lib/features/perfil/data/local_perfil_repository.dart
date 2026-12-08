import 'package:shared_preferences/shared_preferences.dart';

import '../domain/perfil_repository.dart';
import '../domain/recordatorios.dart';

/// Los recordatorios son preferencias del dispositivo: la API no los
/// gestiona, así que se guardan localmente en el dispositivo.
class LocalPerfilRepository implements PerfilRepository {
  const LocalPerfilRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _entrada = 'recordatorio-entrada';
  static const _almuerzo = 'recordatorio-almuerzo';
  static const _vacaciones = 'recordatorio-vacaciones';

  @override
  Future<Recordatorios> obtenerRecordatorios() async => Recordatorios(
    entradaManana: _prefs.getBool(_entrada) ?? true,
    almuerzo: _prefs.getBool(_almuerzo) ?? false,
    estadoVacaciones: _prefs.getBool(_vacaciones) ?? true,
  );

  @override
  Future<void> guardarRecordatorios(Recordatorios r) async {
    await _prefs.setBool(_entrada, r.entradaManana);
    await _prefs.setBool(_almuerzo, r.almuerzo);
    await _prefs.setBool(_vacaciones, r.estadoVacaciones);
  }
}
