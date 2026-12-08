import '../../../core/network/api_client.dart';
import '../domain/auth_repository.dart';
import '../domain/usuario.dart';

class ApiAuthRepository implements AuthRepository {
  const ApiAuthRepository(this._api);

  final ApiClient _api;

  @override
  Future<SesionIniciada> signIn({
    required String username,
    required String password,
  }) async {
    final json = await _api.post(
      '/auth/login',
      body: {'username': username.trim(), 'password': password},
      auth: false,
    ) as Map<String, dynamic>;
    final user = (json['user'] ?? json['usuario']) as Map<String, dynamic>;
    return (
      accessToken: json['accessToken'] as String,
      usuario: Usuario.fromJson(user),
    );
  }

  @override
  Future<Usuario> me() async =>
      Usuario.fromJson(await _api.get('/auth/me') as Map<String, dynamic>);

  @override
  Future<void> signOut() => _api.post('/auth/logout');
}
