/// Error controlado que se puede mostrar al usuario tal cual.
class AppException implements Exception {
  const AppException(this.message);
  final String message;

  @override
  String toString() => message;
}
