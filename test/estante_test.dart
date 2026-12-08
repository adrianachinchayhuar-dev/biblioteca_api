import 'package:app_biblioteca/models/libro.dart';
import 'package:app_biblioteca/theme/app_theme.dart';
import 'package:app_biblioteca/widgets/estante.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Libro libro(String id, String titulo,
        {int paginas = 300,
        String estado = EstadoLibro.leido,
        String genero = 'Ficción',
        int calificacion = 0}) =>
    Libro(
      id: id,
      titulo: titulo,
      autor: 'Autor',
      paginasTotal: paginas,
      estado: estado,
      genero: genero,
      calificacion: calificacion,
      fechaRegistro: DateTime(2026),
    );

void main() {
  final libros = [
    libro('1', 'Dune', paginas: 688, calificacion: 5, genero: 'Ciencia ficción'),
    libro('2', 'El principito', paginas: 96, estado: EstadoLibro.leyendo),
  ];

  test('agrupa por estado, género y calificación con sus contadores', () {
    final estado = agruparEnRepisas(libros, AgrupacionEstante.estado);
    expect(estado.map((r) => (r.nombre, r.libros.length)),
        [('Quiero leer', 0), ('Leyendo', 1), ('Leído', 1)]);
    final genero = agruparEnRepisas(libros, AgrupacionEstante.genero);
    expect(genero.map((r) => r.nombre), ['Ciencia ficción', 'Ficción']);
    final nota = agruparEnRepisas(libros, AgrupacionEstante.calificacion);
    expect(nota.map((r) => r.nombre), ['★★★★★', 'Sin calificar']);
  });

  test('un libro con más páginas tiene un lomo más ancho', () {
    final grueso = medidasLomo(libros[0]);
    final fino = medidasLomo(libros[1]);
    expect(grueso.width, greaterThan(fino.width));
    expect(grueso.height, lessThanOrEqualTo(190));
  });

  testWidgets('tocar un lomo anima la salida y abre el libro una sola vez', (t) async {
    final abiertos = <String>[];
    await t.pumpWidget(MaterialApp(
      theme: AppTheme.claro(),
      home: Scaffold(
        body: RepisaMadera(
          libros: libros,
          prefijo: 'estante',
          onAbrir: (l, tag) async => abiertos.add(tag),
        ),
      ),
    ));
    expect(find.text('Dune'), findsOneWidget);
    await t.tap(find.text('Dune'));
    await t.pump(const Duration(milliseconds: 100));
    expect(abiertos, isEmpty); // todavía está saliendo
    await t.tap(find.text('Dune'), warnIfMissed: false);
    await t.pumpAndSettle();
    expect(abiertos, ['estante_1']);
    expect(t.takeException(), isNull);
  });
}
