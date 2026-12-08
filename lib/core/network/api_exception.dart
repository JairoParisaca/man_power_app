import 'dart:convert';

import '../errors/app_exception.dart';

/// Error HTTP de la API con un mensaje listo para mostrar.
class ApiException extends AppException {
  const ApiException(
    super.message, {
    required this.statusCode,
    this.fieldErrors = const {},
  });

  /// Construye el error a partir del cuerpo JSON de la API, que puede ser
  /// `{message, error, statusCode}` o `{message, fieldErrors}`; `message`
  /// también puede llegar como arreglo.
  factory ApiException.fromResponse(int statusCode, String body) {
    String? message;
    var fieldErrors = <String, String>{};
    try {
      final json = jsonDecode(body);
      if (json is Map<String, dynamic>) {
        final m = json['message'];
        message = switch (m) {
          final String s => s,
          final List<dynamic> l => l.map((e) => '$e').join('\n'),
          _ => null,
        };
        final fe = json['fieldErrors'];
        if (fe is Map) {
          fieldErrors = fe.map((k, v) => MapEntry('$k', '$v'));
        }
      }
    } on FormatException {
      // Cuerpo no JSON: se usa el mensaje por defecto.
    }

    return ApiException(
      _mensajeVisible(statusCode, message, fieldErrors),
      statusCode: statusCode,
      fieldErrors: fieldErrors,
    );
  }

  final int statusCode;

  /// Errores por campo (`motivo`, `dias.0.fecha`, ...).
  final Map<String, String> fieldErrors;

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;

  static String _mensajeVisible(
    int status,
    String? message,
    Map<String, String> fieldErrors,
  ) {
    if (status == 429) {
      return 'Demasiados intentos. Espera unos minutos y vuelve a intentarlo.';
    }
    if (status >= 500) {
      return 'El servicio no está disponible en este momento. '
          'Inténtalo más tarde.';
    }
    if (status == 401 && (message == null || message == 'Unauthorized')) {
      return 'Tu sesión expiró. Inicia sesión de nuevo.';
    }
    final base = (message == null || message.isEmpty)
        ? 'No se pudo completar la operación ($status).'
        : message;
    if (fieldErrors.isEmpty) return base;
    return '$base\n${fieldErrors.values.join('\n')}';
  }
}

/// Fallo de conexión (sin red, DNS, timeout...).
class NetworkException extends AppException {
  const NetworkException()
    : super(
        'No pudimos conectar con el servidor. Revisa tu conexión a internet.',
      );
}
