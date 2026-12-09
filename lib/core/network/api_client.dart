import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'api_exception.dart';
import 'api_transport.dart';

/// Cliente JSON de la API: añade cabeceras y token Bearer, decodifica la
/// respuesta y convierte los errores en [ApiException] / [NetworkException].
class ApiClient {
  ApiClient({
    required this.transport,
    required this.token,
    this.onUnauthorized,
    this.appId = 'kais-man-power-app',
  });

  final ApiTransport transport;

  /// Token vigente (se lee en cada petición).
  final String? Function() token;
  final String appId;

  /// Se invoca cuando una petición autenticada recibe 401 (token vencido o
  /// inválido) con el token indicado: la app debe borrar esa sesión.
  final void Function(String token)? onUnauthorized;

  Future<dynamic> get(String path, {Map<String, String> query = const {}}) =>
      _send('GET', path, query: query);

  Future<dynamic> post(String path, {Object? body, bool auth = true}) =>
      _send('POST', path, body: body, auth: auth);

  Future<dynamic> patch(String path, {Object? body}) =>
      _send('PATCH', path, body: body);

  Future<dynamic> _send(
    String method,
    String path, {
    Map<String, String> query = const {},
    Object? body,
    bool auth = true,
  }) async {
    final token = auth ? this.token() : null;
    final headers = <String, String>{
      'Accept': 'application/json',
      'X-App-ID': appId,
      if (body != null) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    final ApiResponse res;
    try {
      res = await transport.send(
        ApiRequest(
          method: method,
          path: path,
          query: query,
          body: body,
          headers: headers,
        ),
      );
    } on SocketException {
      throw const NetworkException();
    } on TimeoutException {
      throw const NetworkException();
    } on http.ClientException {
      throw const NetworkException();
    } on HandshakeException {
      throw const NetworkException();
    }

    if (!res.isSuccess) {
      final error = ApiException.fromResponse(
        res.statusCode,
        res.body,
        headers: res.headers,
      );
      if (error.isUnauthorized && token != null) onUnauthorized?.call(token);
      throw error;
    }
    // 204 (logout) no lleva cuerpo.
    if (res.statusCode == 204 || res.body.trim().isEmpty) return null;
    return jsonDecode(res.body);
  }
}
