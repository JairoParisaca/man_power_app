import '../../../shared/domain/empleado.dart';

/// Contrato de autenticación. La implementación real (API) reemplazará a
/// `MockAuthRepository` sin tocar la capa de presentación.
abstract interface class AuthRepository {
  Future<Empleado> signIn({required String username, required String password});

  Future<void> signOut();
}
