import 'dart:convert';
import 'dart:io';

import '../errors/app_exception.dart';

/// Error HTTP de la API con un mensaje listo para mostrar.
class ApiException extends AppException {
  const ApiException(
    super.message, {
    required this.statusCode,
    this.fieldErrors = const {},
    this.retryAfter,
  });

  /// Construye el error a partir del cuerpo JSON de la API, que puede ser
  /// `{message, error, statusCode}` o `{message, fieldErrors}`; `message`
  /// también puede llegar como arreglo.
  factory ApiException.fromResponse(
    int statusCode,
    String body, {
    Map<String, String> headers = const {},
  }) {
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

    final retryAfter = parseRetryAfter(headers['retry-after']);
    return ApiException(
      _mensajeVisible(statusCode, message, fieldErrors, retryAfter),
      statusCode: statusCode,
      fieldErrors: fieldErrors,
      retryAfter: retryAfter,
    );
  }

  /// `Retry-After` en segundos o como fecha HTTP; `null` si no viene.
  static Duration? parseRetryAfter(String? valor, {DateTime? ahora}) {
    if (valor == null || valor.trim().isEmpty) return null;
    final segundos = int.tryParse(valor.trim());
    if (segundos != null) return Duration(seconds: segundos < 0 ? 0 : segundos);
    try {
      final fecha = HttpDate.parse(valor.trim());
      final d = fecha.difference(ahora ?? DateTime.now().toUtc());
      return d.isNegative ? Duration.zero : d;
    } on FormatException {
      return null;
    } on HttpException {
      return null;
    }
  }

  final int statusCode;

  /// Errores por campo (`motivo`, `dias.0.fecha`, ...).
  final Map<String, String> fieldErrors;

  /// Espera indicada por el servidor ante un 429 (`Retry-After`).
  final Duration? retryAfter;

  bool get isUnauthorized => statusCode == 401;
  bool get isNotFound => statusCode == 404;

  static String _mensajeVisible(
    int status,
    String? message,
    Map<String, String> fieldErrors,
    Duration? retryAfter,
  ) {
    if (status == 429) {
      if (retryAfter == null) {
        return 'Demasiados intentos. Espera unos minutos y vuelve a intentarlo.';
      }
      final s = retryAfter.inSeconds;
      final espera = s < 60
          ? '$s ${s == 1 ? 'segundo' : 'segundos'}'
          : '${(s / 60).ceil()} min';
      return 'Demasiados intentos. Espera $espera y vuelve a intentarlo.';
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

/// Reintentos automáticos de las lecturas (providers de Riverpod): solo
/// fallos recuperables y pocas veces. Los errores permanentes (400, 403,
/// 404, ...) no se repiten. Ante un 429 se espera lo que pida el servidor.
Duration? reintentoLectura(int intento, Object error) {
  if (error is NetworkException) {
    return intento < 2 ? Duration(seconds: 1 << intento) : null;
  }
  if (error is ApiException) {
    if (error.statusCode == 429) {
      final espera = error.retryAfter;
      return intento == 0 &&
              espera != null &&
              espera <= const Duration(seconds: 30)
          ? espera
          : null;
    }
    if (error.statusCode >= 500) {
      return intento < 2 ? Duration(seconds: 1 << intento) : null;
    }
  }
  return null;
}
