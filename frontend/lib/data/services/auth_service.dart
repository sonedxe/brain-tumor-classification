import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config.dart';
import 'api_service.dart';

/// Servicio de autenticacion (camino opcional).
///
/// El analisis funciona sin cuenta. El login solo sirve para el historial
/// por usuario y para las capturas del informe (RF-01/02/03).
class AuthService {
  AuthService({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? AppConfig.apiBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  Uri _endpoint(String path) {
    final base = Uri.parse(_baseUrl);
    final segments = [
      ...base.pathSegments.where((s) => s.isNotEmpty),
      ...path.split('/').where((s) => s.isNotEmpty),
    ];
    return base.replace(pathSegments: segments);
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    try {
      final response = await _client
          .post(
            _endpoint(path),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(AppConfig.requestTimeout);
      final decoded = _decodeObject(response);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return decoded.cast<String, dynamic>();
      }
      final detail = decoded['detail']?.toString();
      throw ApiException(
        detail ?? 'Error ${response.statusCode}',
        statusCode: response.statusCode,
      );
    } on http.ClientException {
      throw const ApiException(
        'No hay conexión con el servidor. Verifica tu red e intenta de nuevo.',
        isNetwork: true,
      );
    } on TimeoutException {
      throw const ApiException(
        'El servidor tardó demasiado en responder',
        isNetwork: true,
      );
    }
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    if (response.bodyBytes.isEmpty) {
      return const {};
    }
    try {
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is Map) {
        return decoded.cast<String, dynamic>();
      }
    } on FormatException {
      // Respuesta no JSON (p. ej. proxy 502): se normaliza como error vacío.
    }
    return const {};
  }

  Future<Map<String, dynamic>> login(String email, String password) =>
      _post('auth/login', {'email': email, 'password': password});

  Future<Map<String, dynamic>> register(String name, String email, String password) =>
      _post('auth/register', {'name': name, 'email': email, 'password': password});

  /// Rota el refresh token y devuelve una nueva respuesta de autenticación.
  Future<Map<String, dynamic>> refresh(String refreshToken) =>
      _post('auth/refresh', {'refresh_token': refreshToken});

  /// Revoca la sesión en el backend. El backend responde 204 incluso si el
  /// token ya no existe, así que solo se propaga el error de red/esquema.
  Future<void> logout(String refreshToken) async {
    try {
      final response = await _client
          .post(
            _endpoint('auth/logout'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'refresh_token': refreshToken}),
          )
          .timeout(AppConfig.requestTimeout);
      if (response.statusCode != 204) {
        final decoded = _decodeObject(response);
        throw ApiException(
          decoded['detail']?.toString() ?? 'Error ${response.statusCode}',
          statusCode: response.statusCode,
        );
      }
    } on http.ClientException {
      throw const ApiException(
        'No hay conexión con el servidor.',
        isNetwork: true,
      );
    } on TimeoutException {
      throw const ApiException(
        'El servidor tardó demasiado en responder',
        isNetwork: true,
      );
    }
  }

  void dispose() => _client.close();
}
