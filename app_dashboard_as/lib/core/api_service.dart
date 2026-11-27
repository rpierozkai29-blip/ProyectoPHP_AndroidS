import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';

/// Error controlado de la API con un mensaje listo para mostrar al usuario.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  bool get isUnauthorized => statusCode == 401;

  @override
  String toString() => message;
}

/// Datos básicos del usuario autenticado.
class Usuario {
  final int id;
  final String nombre;
  final String usuario;
  final String rol;

  const Usuario({
    required this.id,
    required this.nombre,
    required this.usuario,
    required this.rol,
  });

  factory Usuario.fromJson(Map<String, dynamic> json) => Usuario(
    id: int.tryParse('${json['id']}') ?? 0,
    nombre: '${json['nombre'] ?? ''}',
    usuario: '${json['usuario'] ?? ''}',
    rol: '${json['rol'] ?? ''}',
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'nombre': nombre,
    'usuario': usuario,
    'rol': rol,
  };
}

/// Cliente HTTP único para toda la app.
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static const _kToken = 'auth_token';
  static const _kUsuario = 'auth_usuario';

  /// Se invoca cuando el servidor rechaza el token (sesión vencida o revocada).
  VoidCallback? onSesionExpirada;

  http.Client _client = http.Client();
  String? _token;
  Usuario? usuarioActual;

  @visibleForTesting
  set client(http.Client c) => _client = c;

  Future<String?> _leerToken() async {
    if (_token != null) return _token;
    final prefs = await SharedPreferences.getInstance();
    _token = prefs.getString(_kToken);
    final u = prefs.getString(_kUsuario);
    if (u != null) {
      try {
        usuarioActual = Usuario.fromJson(jsonDecode(u));
      } catch (_) {}
    }
    return _token;
  }

  Future<bool> tieneSesionGuardada() async => (await _leerToken()) != null;

  Future<Usuario> login(String usuario, String password) async {
    final data = await _request(
      'POST',
      '/login',
      body: {'usuario': usuario.trim(), 'password': password},
      autenticado: false,
    );

    final token = data['access_token'] as String?;
    if (token == null) {
      throw const ApiException('Respuesta inválida del servidor.');
    }
    final user = Usuario.fromJson(Map<String, dynamic>.from(data['user']));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kToken, token);
    await prefs.setString(_kUsuario, jsonEncode(user.toJson()));
    _token = token;
    usuarioActual = user;
    return user;
  }

  /// Valida el token guardado contra el servidor.
  Future<Usuario> perfil() async {
    final data = await _request('GET', '/me', notificarExpiracion: false);
    usuarioActual = Usuario.fromJson(Map<String, dynamic>.from(data));
    return usuarioActual!;
  }

  Future<void> logout() async {
    try {
      if (await _leerToken() != null) {
        await _request('POST', '/logout', notificarExpiracion: false);
      }
    } catch (_) {
      // Aunque el servidor no responda, se cierra la sesión localmente
    }
    await borrarSesionLocal();
  }

  Future<void> borrarSesionLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kToken);
    await prefs.remove(_kUsuario);
    _token = null;
    usuarioActual = null;
  }

  /// GET a un endpoint de reportes con parámetros opcionales (se omiten los nulos).
  Future<dynamic> get(String path, {Map<String, Object?> query = const {}}) {
    return _request('GET', path, query: query);
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, Object?> query = const {},
    Map<String, Object?>? body,
    bool autenticado = true,
    bool notificarExpiracion = true,
  }) async {
    final params = <String, String>{
      for (final e in query.entries)
        if (e.value != null) e.key: '${e.value}',
    };
    final uri = Uri.parse('${ApiConfig.baseUrl}$path')
        .replace(queryParameters: params.isEmpty ? null : params);

    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
    };
    if (autenticado) {
      final token = await _leerToken();
      if (token == null) {
        throw const ApiException('Sesión no iniciada.', statusCode: 401);
      }
      headers['Authorization'] = 'Bearer $token';
    }

    http.Response res;
    try {
      final req = method == 'POST'
          ? _client.post(uri, headers: headers, body: jsonEncode(body ?? {}))
          : _client.get(uri, headers: headers);
      res = await req.timeout(ApiConfig.timeout);
    } on TimeoutException {
      throw const ApiException(
        'El servidor tardó demasiado en responder. Inténtalo de nuevo.',
      );
    } catch (_) {
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica el cable USB, '
        'que el servidor Laravel esté encendido y ejecuta "adb reverse tcp:8000 tcp:8000".',
      );
    }

    dynamic data;
    try {
      data = res.body.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
    } catch (_) {
      data = null;
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return data;

    final mensajeServidor = data is Map ? data['message']?.toString() : null;

    if (res.statusCode == 401 && autenticado) {
      await borrarSesionLocal();
      if (notificarExpiracion) onSesionExpirada?.call();
      throw const ApiException(
        'Tu sesión expiró. Vuelve a iniciar sesión.',
        statusCode: 401,
      );
    }

    final mensaje = switch (res.statusCode) {
      401 || 403 || 429 || 422 => mensajeServidor ?? 'Solicitud no válida.',
      >= 500 =>
        'Error en el servidor (${res.statusCode}). Revisa los logs de Laravel.',
      _ => mensajeServidor ?? 'Error inesperado (${res.statusCode}).',
    };
    throw ApiException(mensaje, statusCode: res.statusCode);
  }
}
