import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/libro.dart';

/// Error de la API con un mensaje listo para mostrar al usuario.
class ApiException implements Exception {
  final String mensaje;
  const ApiException(this.mensaje);

  @override
  String toString() => mensaje;
}

/// Cliente HTTP del recurso `libros` de MockAPI: GET, POST, PUT y DELETE.
class LibroApiService {
  LibroApiService({http.Client? cliente}) : _cliente = cliente ?? http.Client();

  static const String baseUrl =
      'https://6b1877e2024dcaf4a4c15bf0.mockapi.io/api/v1/libros';
  static const Duration _timeout = Duration(seconds: 15);
  static const Map<String, String> _headers = {
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json',
  };

  final http.Client _cliente;

  Uri _uri([String? id]) => Uri.parse(id == null ? baseUrl : '$baseUrl/$id');

  // ───────────────────────── GET ─────────────────────────
  /// GET /libros: todos los libros.
  Future<List<Libro>> obtenerTodos() async {
    final r = await _enviar(() => _cliente.get(_uri(), headers: _headers));
    final datos = _decodificar(r);
    if (datos is! List) throw const ApiException('Respuesta inesperada del servidor');
    return datos
        .whereType<Map>()
        .map((m) => Libro.fromJson(Map<String, dynamic>.from(m)))
        .toList();
  }

  /// GET /libros/:id: un libro.
  Future<Libro> obtener(String id) async {
    final r = await _enviar(() => _cliente.get(_uri(id), headers: _headers));
    return _libro(r);
  }

  // ───────────────────────── POST ─────────────────────────
  /// POST /libros: crea un libro y devuelve el libro con el id de MockAPI.
  Future<Libro> crear(Libro libro) async {
    final r = await _enviar(() => _cliente.post(_uri(),
        headers: _headers, body: jsonEncode(libro.toJson())));
    return _libro(r);
  }

  // ───────────────────────── PUT ─────────────────────────
  /// PUT /libros/:id: actualiza un libro existente.
  Future<Libro> actualizar(Libro libro) async {
    final id = libro.id;
    if (id == null) throw const ApiException('El libro no tiene id');
    final r = await _enviar(() => _cliente.put(_uri(id),
        headers: _headers, body: jsonEncode(libro.toJson())));
    return _libro(r);
  }

  // ───────────────────────── DELETE ─────────────────────────
  /// DELETE /libros/:id: elimina un libro.
  Future<void> eliminar(String id) async {
    await _enviar(() => _cliente.delete(_uri(id), headers: _headers));
  }

  // ───────────────────────── Auxiliares ─────────────────────────
  Libro _libro(http.Response r) {
    final datos = _decodificar(r);
    if (datos is! Map) throw const ApiException('Respuesta inesperada del servidor');
    return Libro.fromJson(Map<String, dynamic>.from(datos));
  }

  dynamic _decodificar(http.Response r) {
    try {
      return jsonDecode(utf8.decode(r.bodyBytes));
    } on FormatException {
      throw const ApiException('El servidor devolvió datos no válidos');
    }
  }

  /// Ejecuta la petición y traduce los fallos a mensajes entendibles.
  Future<http.Response> _enviar(Future<http.Response> Function() peticion) async {
    final http.Response r;
    try {
      r = await peticion().timeout(_timeout);
    } on SocketException {
      throw const ApiException('Sin conexión a internet. Revisa tu red e inténtalo de nuevo.');
    } on TimeoutException {
      throw const ApiException('El servidor tardó demasiado en responder.');
    } on http.ClientException {
      throw const ApiException('No se pudo conectar con el servidor.');
    }
    if (r.statusCode >= 200 && r.statusCode < 300) return r;
    throw ApiException(switch (r.statusCode) {
      404 => 'El libro ya no existe en el servidor.',
      429 => 'Demasiadas peticiones. Espera un momento.',
      >= 500 => 'El servidor tuvo un problema (${r.statusCode}).',
      _ => 'Error del servidor (${r.statusCode}).',
    });
  }
}
