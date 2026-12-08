import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_biblioteca/theme/app_theme.dart';
import 'package:app_biblioteca/widgets/componentes.dart';

void main() {
  for (final escala in [1.0, 1.5, 2.0]) {
    for (final i in [0, 1, 2, 3, 4, 5]) {
      testWidgets('nav 360dp escala $escala tab $i', (t) async {
        t.view.physicalSize = const Size(720, 1440);
        t.view.devicePixelRatio = 2; // 360 dp de ancho
        await t.pumpWidget(MaterialApp(
          theme: AppTheme.claro(),
          builder: (c, w) => MediaQuery(
              data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(escala)),
              child: w!),
          home: Scaffold(
              bottomNavigationBar:
                  BarraNavegacionFlotante(indice: i, onCambio: (_) {})),
        ));
        await t.pump(const Duration(seconds: 1));
        expect(t.takeException(), isNull);
      });
    }
  }
}
