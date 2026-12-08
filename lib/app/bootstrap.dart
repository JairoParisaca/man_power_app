import 'package:flutter_riverpod/misc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/app_config.dart';
import '../core/storage/preferences.dart';

/// Overrides de arranque: preferencias ya cargadas y la configuración del
/// `.env` (`API_BASE_URL`).
List<Override> appOverrides({
  required SharedPreferences prefs,
  AppConfig? config,
}) {
  return [
    sharedPreferencesProvider.overrideWithValue(prefs),
    appConfigProvider.overrideWithValue(config ?? AppConfig.fromEnvironment()),
  ];
}
