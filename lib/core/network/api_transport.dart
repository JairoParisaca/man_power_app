import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Petición HTTP ya resuelta (ruta relativa a la URL base + cabeceras).
@immutable
class ApiRequest {
  const ApiRequest({
    required this.method,
    required this.path,
    this.query = const {},
    this.body,
    this.headers = const {},
  });

  final String method;

  /// Ruta relativa a la URL base, p. ej. `/auth/login`.
  final String path;
  final Map<String, String> query;

  /// Cuerpo serializable a JSON, o `null` si no lleva body.
  final Object? body;
  final Map<String, String> headers;
}

/// Respuesta cruda: código y cuerpo (texto JSON o vacío).
@immutable
class ApiResponse {
  const ApiResponse(this.statusCode, [this.body = '']);

  final int statusCode;
  final String body;

  bool get isSuccess => statusCode >= 200 && statusCode < 300;
}

/// Envía peticiones. La app usa [HttpApiTransport]; las pruebas lo
/// sustituyen por un backend falso en memoria.
abstract interface class ApiTransport {
  Future<ApiResponse> send(ApiRequest request);
}

/// Transporte real sobre `package:http`.
class HttpApiTransport implements ApiTransport {
  HttpApiTransport({
    required this.baseUrl,
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client();

  /// URL base con el prefijo `/api`, sin barra final.
  final String baseUrl;
  final Duration timeout;
  final http.Client _client;

  Uri _uri(ApiRequest r) {
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final uri = Uri.parse('$base${r.path}');
    return r.query.isEmpty ? uri : uri.replace(queryParameters: r.query);
  }

  @override
  Future<ApiResponse> send(ApiRequest request) async {
    final req = http.Request(request.method, _uri(request))
      ..headers.addAll(request.headers);
    if (request.body != null) req.body = jsonEncode(request.body);
    final streamed = await _client.send(req).timeout(timeout);
    final res = await http.Response.fromStream(streamed).timeout(timeout);
    return ApiResponse(res.statusCode, utf8.decode(res.bodyBytes));
  }

  void close() => _client.close();
}
