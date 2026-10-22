import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_service.dart';

/// Wrapper HTTP central: inyecta authHeaders, timeout y detecta 401
/// (sesión reemplazada en otro dispositivo) para cerrar sesión local.
class ApiClient {
  ApiClient._();

  static const Duration _timeout = Duration(seconds: 10);

  static Future<http.Response> get(String path, {Map<String, String>? headers}) {
    return _send(() => http.get(
          Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: _mergeHeaders(headers),
        ));
  }

  static Future<http.Response> post(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) {
    return _send(() => http.post(
          Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: _mergeHeaders(headers, hasBody: body != null),
          body: body != null ? jsonEncode(body) : null,
        ));
  }

  static Future<http.Response> put(
    String path, {
    Object? body,
    Map<String, String>? headers,
  }) {
    return _send(() => http.put(
          Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: _mergeHeaders(headers, hasBody: body != null),
          body: body != null ? jsonEncode(body) : null,
        ));
  }

  static Future<http.Response> delete(String path, {Map<String, String>? headers}) {
    return _send(() => http.delete(
          Uri.parse('${ApiConfig.baseUrl}$path'),
          headers: _mergeHeaders(headers),
        ));
  }

  static Map<String, String> _mergeHeaders(Map<String, String>? extra, {bool hasBody = true}) {
    return {
      if (hasBody) 'Content-Type': 'application/json',
      ...AuthService.authHeaders,
      ...?extra,
    };
  }

  static Future<http.Response> _send(Future<http.Response> Function() request) async {
    final response = await request().timeout(_timeout);
    if (response.statusCode == 401) {
      await AuthService.onSesionExpirada(codigo: AuthService.codigo401(response));
    }
    return response;
  }
}
