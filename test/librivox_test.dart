import 'dart:convert';

import 'package:app_biblioteca/screens/escuchar_screen.dart';
import 'package:app_biblioteca/screens/reproductor_screen.dart';
import 'package:app_biblioteca/services/libro_api_service.dart' show ApiException;
import 'package:app_biblioteca/services/librivox_service.dart';
import 'package:app_biblioteca/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response respuesta(List<Map<String, Object?>> libros) =>
    http.Response.bytes(utf8.encode(jsonEncode({'books': libros})), 200);

Map<String, Object?> json(String id, String titulo, String idioma) => {
      'id': id,
      'title': titulo,
      'language': idioma,
      'totaltimesecs': 29283,
      'authors': [
        {'first_name': 'Benito', 'last_name': 'Pérez Galdós'}
      ],
    };

void main() {
  test('busca por el comienzo del título sin el artículo', () async {
    late Uri pedida;
    final api = LibrivoxService(cliente: MockClient((r) async {
      pedida = r.url;
      return respuesta([json('1', 'cocodrilo', 'Spanish')]);
    }));
    final p = await api.buscar(texto: 'El cocodrilo');
    expect(pedida.queryParameters['title'], '^cocodrilo');
    expect(p.libros.single.autor, 'Benito Pérez Galdós');
    expect(p.libros.single.duracionTexto, '8 h 08 min');
    expect(p.libros.single.idiomaEtiqueta, 'Español');
    expect(p.hayMas, isFalse);
  });

  test('el filtro en español descarta otros idiomas', () async {
    final api = LibrivoxService(
        cliente: MockClient((_) async =>
            respuesta([json('1', 'Uno', 'Spanish'), json('2', 'Two', 'English')])));
    final p = await api.buscar(soloEspanol: true);
    expect(p.libros.map((a) => a.id), ['1']);
  });

  test('lee los capítulos del detalle', () async {
    final api = LibrivoxService(
        cliente: MockClient((_) async => respuesta([
              {
                ...json('567', 'Don Quijote 1', 'Spanish'),
                'sections': [
                  {
                    'section_number': '1',
                    'title': 'Tasa &amp; El Rey',
                    'listen_url': 'http://example.com/1.mp3',
                    'playtime': '420',
                  }
                ],
              }
            ])));
    final c = (await api.detalle('567')).capitulos.single;
    expect(c.titulo, 'Tasa & El Rey');
    expect(c.url, 'https://example.com/1.mp3');
    expect(reloj(c.duracion), '7:00');
  });

  test('404 significa sin resultados y 500 es un error', () async {
    final vacio = LibrivoxService(cliente: MockClient((_) async => http.Response('', 404)));
    expect((await vacio.buscar(texto: 'zzz')).libros, isEmpty);
    final roto = LibrivoxService(cliente: MockClient((_) async => http.Response('', 500)));
    expect(roto.buscar(), throwsA(isA<ApiException>()));
  });

  test('adelantar y retroceder 15 s no se sale del capítulo', () {
    const s = Duration(seconds: 15);
    const total = Duration(seconds: 100);
    expect(saltar(const Duration(seconds: 5), -s, total), Duration.zero);
    expect(saltar(const Duration(seconds: 95), s, total), total);
    expect(saltar(const Duration(seconds: 40), s, total), const Duration(seconds: 55));
  });

  testWidgets('Escuchar muestra el error y permite reintentar', (t) async {
    var fallar = true;
    final api = LibrivoxService(cliente: MockClient((_) async {
      if (fallar) throw http.ClientException('sin red');
      return respuesta([
        {...json('1', 'Marianela', 'Spanish'), 'coverart_thumbnail': ''}
      ]);
    }));
    t.view.physicalSize = const Size(720, 1440);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
        theme: AppTheme.claro(), home: Scaffold(body: EscucharScreen(servicio: api))));
    await t.pumpAndSettle();
    expect(find.text('Reintentar'), findsOneWidget);

    fallar = false;
    await t.ensureVisible(find.text('Reintentar'));
    await t.tap(find.text('Reintentar'));
    await t.pumpAndSettle();
    expect(find.text('Marianela'), findsWidgets);
    expect(find.text('Español · 8 h 08 min'), findsOneWidget);
  });
}
