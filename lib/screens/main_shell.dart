import 'package:flutter/material.dart';

import '../widgets/componentes.dart';
import 'biblioteca_screen.dart';
import 'calendario_screen.dart';
import 'inicio_screen.dart';
import 'navegacion.dart';
import 'perfil_screen.dart';

/// Contenedor principal con la barra de navegación inferior flotante.
class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Nav.tab,
      builder: (_, indice, _) => Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: indice,
          children: const [
            InicioScreen(),
            BibliotecaScreen(),
            CalendarioScreen(),
            PerfilScreen(),
          ],
        ),
        bottomNavigationBar: BarraNavegacionFlotante(
          indice: indice,
          onCambio: (i) => Nav.tab.value = i,
        ),
      ),
    );
  }
}
