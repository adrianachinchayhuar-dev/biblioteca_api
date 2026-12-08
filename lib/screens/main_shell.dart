import 'package:flutter/material.dart';

import '../widgets/componentes.dart';
import 'biblioteca_screen.dart';
import 'calendario_screen.dart';
import 'escuchar_screen.dart';
import 'estante_screen.dart';
import 'inicio_screen.dart';
import 'navegacion.dart';
import 'perfil_screen.dart';

/// Contenedor principal con la barra de navegación inferior flotante.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // Estante y Escuchar descargan colores y datos: se crean al visitarlos.
  final _visitadas = <int>{};

  Widget _perezosa(int i, Widget pantalla) =>
      _visitadas.contains(i) ? pantalla : const SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Nav.tab,
      builder: (_, indice, _) {
        _visitadas.add(indice);
        return Scaffold(
          extendBody: true,
          body: IndexedStack(
            index: indice,
            children: [
              const InicioScreen(),
              const BibliotecaScreen(),
              _perezosa(2, const EstanteScreen()),
              _perezosa(3, const EscucharScreen()),
              const CalendarioScreen(),
              const PerfilScreen(),
            ],
          ),
          bottomNavigationBar: BarraNavegacionFlotante(
            indice: indice,
            onCambio: (i) => Nav.tab.value = i,
          ),
        );
      },
    );
  }
}
