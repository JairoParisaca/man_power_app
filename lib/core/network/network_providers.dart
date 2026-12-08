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
  @override
  String? build() => null;

  void set(String? token) => state = token;

  /// La API respondió 401 con este token: la sesión ya no es válida.
  void expire() {
    if (state == null) return;
    state = null;
    ref.read(tokenStorageProvider).clear();
  }
}

final sessionTokenProvider = NotifierProvider<SessionTokenController, String?>(
  SessionTokenController.new,
);

final apiClientProvider = Provider<ApiClient>(
  (ref) => ApiClient(
    transport: ref.watch(apiTransportProvider),
    token: () => ref.read(sessionTokenProvider),
    onUnauthorized: () => ref.read(sessionTokenProvider.notifier).expire(),
  ),
);
