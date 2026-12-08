import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:app_biblioteca/models/libro.dart';
import 'package:app_biblioteca/screens/detalle_screen.dart';
import 'package:app_biblioteca/theme/app_theme.dart';

void main() {
  setUpAll(() async => initializeDateFormatting('es'));

  for (final url in ['', 'https://covers.openlibrary.org/b/isbn/9780451524935-L.jpg']) {
    testWidgets('detalle -> editar -> volver (url="$url")', (t) async {
      t.view.physicalSize = const Size(720, 1440);
      t.view.devicePixelRatio = 2;
      final libro = Libro(
        id: '1', titulo: '1984', autor: 'Orwell', genero: 'Distopía',
        anioPublicacion: 1949, paginasTotal: 328, paginaActual: 100,
        estado: EstadoLibro.leyendo, portadaUrl: url,
        fechaRegistro: DateTime.now(),
        fechaRecordatorio: DateTime.now().add(const Duration(days: 1)),
      );
      await t.pumpWidget(MaterialApp(
        theme: AppTheme.claro(),
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: Scaffold(body: Builder(builder: (c) => TextButton(
          onPressed: () => Navigator.of(c).push(MaterialPageRoute(
              builder: (_) => DetalleScreen(libro: libro, heroTag: 'x'))),
          child: const Text('abrir')))),
      ));
      await t.tap(find.text('abrir'));
      await t.pump(const Duration(milliseconds: 100)); await t.pump(const Duration(seconds: 1));
      await t.tap(find.byIcon(Icons.edit_outlined));
      await t.pump(const Duration(milliseconds: 100));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('Editar libro'), findsOneWidget);
      await t.enterText(find.byType(TextFormField).first, '1984 b');
      await t.pump();
      await t.tap(find.byType(BackButton));
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      Object? e;
      while ((e = t.takeException()) != null) {
        debugPrint('EXC: ${e.toString().split("\n").first}');
      }
    });
  }
}
Object? tester(WidgetTester t) => t.takeException();
