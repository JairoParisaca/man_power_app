import 'usuario.dart';

/// Resultado del login: token de acceso y usuario de la sesión.
typedef SesionIniciada = ({String accessToken, Usuario usuario});

abstract interface class AuthRepository {
  /// `POST /auth/login`.
  Future<SesionIniciada> signIn({
    required String username,
    required String password,
  });

  /// `GET /auth/me`: identidad y permisos vigentes.
  Future<Usuario> me();

  /// `POST /auth/logout`.
  Future<void> signOut();
}
