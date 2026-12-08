import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Configuración de entorno, leída al compilar desde el `.env` de la raíz:
/// ```
/// flutter run --dart-define-from-file=.env
/// ```
/// Variables:
/// - `API_BASE_URL`: URL base con el prefijo `/api`
///   (p. ej. `https://servidor/api`).
class AppConfig {
  const AppConfig({required this.apiBaseUrl});

  factory AppConfig.fromEnvironment() =>
      const AppConfig(apiBaseUrl: String.fromEnvironment('API_BASE_URL'));

  /// URL base de la API, incluido `/api`.
  final String apiBaseUrl;
}

final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(),
);
