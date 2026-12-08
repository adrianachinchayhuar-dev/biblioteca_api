import 'dart:convert';

import 'package:app_biblioteca/models/libro.dart';
import 'package:app_biblioteca/services/libro_api_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('GET convierte el JSON de MockAPI (id string, favorito bool)', () async {
    final api = LibroApiService(cliente: MockClient((r) async {
      expect(r.method, 'GET');
      expect(r.url.toString(), LibroApiService.baseUrl);
      return http.Response.bytes(
          utf8.encode(jsonEncode([
            {
              'id': '7', 'titulo': 'Cien años de soledad', 'autor': 'García Márquez',
              'genero': 'Realismo mágico', 'anioPublicacion': 1967, 'paginasTotal': 471,
              'paginaActual': '188', 'calificacion': 4, 'estado': 'leyendo', 'resena': '',
              'portadaUrl': '', 'favorito': true,
              'fechaRegistro': '2026-12-01T10:00:00.000', 'fechaRecordatorio': '',
            }
          ])),
          200);
    }));
    final libros = await api.obtenerTodos();
    expect(libros.single.id, '7');
    expect(libros.single.titulo, 'Cien años de soledad');
    expect(libros.single.paginaActual, 188);
    expect(libros.single.favorito, isTrue);
    expect(libros.single.fechaRecordatorio, isNull);
    expect(libros.single.idNotificacion, 7);
  });

  test('POST envía el libro sin id y PUT usa /libros/:id', () async {
    final api = LibroApiService(cliente: MockClient((r) async {
      final body = jsonDecode(r.body) as Map<String, dynamic>;
      expect(body.containsKey('id'), isFalse);
      expect(body['favorito'], isA<bool>());
      if (r.method == 'PUT') expect(r.url.path, endsWith('/libros/3'));
      return http.Response(jsonEncode({...body, 'id': '3'}), r.method == 'POST' ? 201 : 200);
    }));
    final nuevo = Libro(titulo: 'Dune', autor: 'Herbert', fechaRegistro: DateTime(2026));
    final creado = await api.crear(nuevo);
    expect(creado.id, '3');
    final editado = await api.actualizar(creado.copyWith(favorito: true));
    expect(editado.favorito, isTrue);
  });

  test('los errores HTTP se convierten en mensajes para el usuario', () async {
    final api = LibroApiService(
        cliente: MockClient((_) async => http.Response('"Not found"', 404)));
    expect(() => api.eliminar('99'),
        throwsA(isA<ApiException>().having((e) => e.mensaje, 'mensaje', contains('ya no existe'))));
    final caida = LibroApiService(
        cliente: MockClient((_) async => throw http.ClientException('sin red')));
    expect(caida.obtenerTodos(), throwsA(isA<ApiException>()));
  });
}
