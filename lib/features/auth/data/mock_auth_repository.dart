import '../../../core/errors/app_exception.dart';
import '../../../shared/data/mock_empleado.dart';
import '../../../shared/domain/empleado.dart';
import '../domain/auth_repository.dart';

/// Autenticación simulada: acepta cualquier usuario con contraseña de al
/// menos 4 caracteres y devuelve el empleado de prueba.
class MockAuthRepository implements AuthRepository {
  @override
  Future<Empleado> signIn({
    required String username,
    required String password,
  }) async {
    await Future<void>.delayed(mockLatency);
    if (username.trim().isEmpty || password.isEmpty) {
      throw const AppException('Ingresa tu usuario y contraseña.');
    }
    if (password.length < 4) {
      throw const AppException('Usuario o contraseña incorrectos.');
    }
    return empleadoMock;
  }

  @override
  Future<void> signOut() async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }
}
