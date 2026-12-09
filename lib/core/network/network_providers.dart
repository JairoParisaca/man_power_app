import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';
import '../storage/token_storage.dart';
import 'api_client.dart';
import 'api_transport.dart';

/// Dónde se guarda el token (almacenamiento seguro del sistema).
final tokenStorageProvider = Provider<TokenStorage>(
  (ref) => SecureTokenStorage(),
);

/// Transporte HTTP hacia `API_BASE_URL` (definida en el `.env`).
/// (ver `app/bootstrap.dart`).
final apiTransportProvider = Provider<ApiTransport>((ref) {
  final config = ref.watch(appConfigProvider);
  if (config.apiBaseUrl.isEmpty) {
    throw StateError(
      'API_BASE_URL no está definido. Ejecuta con --dart-define-from-file=.env',
    );
  }
  final transport = HttpApiTransport(baseUrl: config.apiBaseUrl);
  ref.onDispose(transport.close);
  return transport;
});

/// Token de la sesión en memoria (la copia persistente vive en
/// [tokenStorageProvider]). `null` = sin sesión.
class SessionTokenController extends Notifier<String?> {
  /// Número del inicio de sesión vigente: cambia con cada token nuevo,
  /// aunque vuelva a entrar la misma cuenta.
  int serie = 0;

  @override
  String? build() => null;

  void set(String? token) {
    if (token != null && token != state) serie++;
    state = token;
  }

  /// La API respondió 401 a una petición hecha con [token]. Solo se cierra la
  /// sesión si ese token sigue vigente: un 401 tardío de una sesión anterior
  /// no afecta a la actual.
  void expire(String token) {
    if (state == null || state != token) return;
    state = null;
    ref.read(tokenStorageProvider).clear();
  }
}

final sessionTokenProvider = NotifierProvider<SessionTokenController, String?>(
  SessionTokenController.new,
);

/// Identificador del inicio de sesión vigente. Los datos privados (asistencias,
/// vacaciones) lo observan: al entrar otra sesión se descartan su caché y las
/// respuestas pendientes de la anterior.
final sesionIdProvider = Provider<int>((ref) {
  ref.watch(sessionTokenProvider);
  return ref.read(sessionTokenProvider.notifier).serie;
});

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    transport: ref.watch(apiTransportProvider),
    token: () => ref.read(sessionTokenProvider),
    onUnauthorized: (token) =>
        ref.read(sessionTokenProvider.notifier).expire(token),
  ),
);
