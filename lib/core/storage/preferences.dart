import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Instancia de [SharedPreferences]. Se sobreescribe en `main()` una vez
/// inicializada, para poder leerla de forma síncrona.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) =>
      throw UnimplementedError('sharedPreferencesProvider no inicializado'),
);
