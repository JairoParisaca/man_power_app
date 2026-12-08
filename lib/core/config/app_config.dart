import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Configuración de entorno.
///
/// Valores inyectables al compilar:
/// ```
/// flutter run --dart-define=USE_MOCK_DATA=false --dart-define=API_BASE_URL=https://api.kais.com
/// ```
class AppConfig {
  const AppConfig({required this.useMockData, required this.apiBaseUrl});

  factory AppConfig.fromEnvironment() => const AppConfig(
    useMockData: bool.fromEnvironment('USE_MOCK_DATA', defaultValue: true),
    apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
  );

  /// `true` mientras no existan los endpoints: los repositorios usan datos mock.
  final bool useMockData;

  /// URL base de la API real.
  final String apiBaseUrl;
}

final appConfigProvider = Provider<AppConfig>(
  (ref) => AppConfig.fromEnvironment(),
);

/// Error explícito para repositorios cuya versión API aún no existe.
Never apiNoImplementada(String repositorio) => throw UnimplementedError(
  '$repositorio: la implementación con API aún no existe. '
  'Ejecuta con USE_MOCK_DATA=true o crea Api$repositorio.',
);
