import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/app_config.dart';
import '../../../shared/domain/empleado.dart';
import '../data/mock_auth_repository.dart';
import '../domain/auth_repository.dart';

/// Punto de inyección del repositorio. Para usar la API real basta con
/// sobreescribir este provider (o cambiar la implementación aquí).
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (ref.watch(appConfigProvider).useMockData) {
    return MockAuthRepository();
  }
  apiNoImplementada(
    'AuthRepository',
  ); // TODO(api): return ApiAuthRepository(...)
});

/// Sesión actual: `null` si no hay empleado autenticado.
class AuthController extends Notifier<Empleado?> {
  @override
  Empleado? build() => null;

  Future<void> signIn(String username, String password) async {
    state = await ref
        .read(authRepositoryProvider)
        .signIn(username: username, password: password);
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = null;
  }
}

final authControllerProvider = NotifierProvider<AuthController, Empleado?>(
  AuthController.new,
);

/// Empleado autenticado. Solo usar dentro de rutas protegidas.
final empleadoActualProvider = Provider<Empleado>((ref) {
  final empleado = ref.watch(authControllerProvider);
  if (empleado == null) throw StateError('No hay sesión activa');
  return empleado;
});
