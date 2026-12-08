import 'package:flutter/material.dart';

import '../services/libro_repository.dart';
import '../models/libro.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes.dart';
import 'navegacion.dart';

/// Biblioteca: cuadrícula/lista con búsqueda, filtros y orden.
class BibliotecaScreen extends StatefulWidget {
  const BibliotecaScreen({super.key});

  @override
  State<BibliotecaScreen> createState() => _BibliotecaScreenState();
}

class _BibliotecaScreenState extends State<BibliotecaScreen> {
  final _repo = LibroRepository.instance;
  final _buscador = TextEditingController();

  List<Libro> _libros = [];
  List<String> _generos = [];
  bool _cuadricula = true;

  String? _estado; // null = todos
  String? _genero;
  bool _soloFavoritos = false;
  OrdenLibros _orden = OrdenLibros.fecha;

  @override
  void initState() {
    super.initState();
    _cargar();
    _repo.addListener(_cargar);
    Nav.busqueda.addListener(_busquedaExterna);
  }

  @override
  void dispose() {
    _repo.removeListener(_cargar);
    Nav.busqueda.removeListener(_busquedaExterna);
    _buscador.dispose();
    super.dispose();
  }

  /// Recibe una búsqueda lanzada desde la pantalla de inicio.
  void _busquedaExterna() {
    _buscador.text = Nav.busqueda.value;
    _cargar();
  }

  /// Aplica búsqueda, filtros y orden sobre la lista descargada de la API.
  void _cargar() {
    if (!mounted) return;
    setState(() {
      _libros = _repo.filtrar(
        estado: _estado,
        genero: _genero,
        busqueda: _buscador.text,
        soloFavoritos: _soloFavoritos,
        orden: _orden,
      );
      _generos = _repo.generos();
    });
  }

  /// Deslizar hacia abajo: vuelve a descargar los libros de la API.
  Future<void> _recargar() async {
    await _repo.cargar();
    if (!mounted) return;
    if (_repo.error != null) {
      mostrarMensaje(context, _repo.error!, error: true);
    } else {
      mostrarMensaje(context, 'Biblioteca actualizada');
    }
  }

  static String _nombreOrden(OrdenLibros o) => switch (o) {
        OrdenLibros.titulo => 'Título',
        OrdenLibros.autor => 'Autor',
        OrdenLibros.calificacion => 'Calificación',
        OrdenLibros.fecha => 'Más recientes',
      };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final hayFiltros = _estado != null ||
        _genero != null ||
        _soloFavoritos ||
        _buscador.text.trim().isNotEmpty;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
            child: Row(children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text('Biblioteca', maxLines: 1, style: tt.headlineMedium),
                ),
              ),
              _iconoBtn(
                  _cuadricula ? Icons.view_list_rounded : Icons.grid_view_rounded,
                  () => setState(() => _cuadricula = !_cuadricula),
                  tooltip: _cuadricula ? 'Ver como lista' : 'Ver como cuadrícula'),
              const SizedBox(width: 8),
              PopupMenuButton<OrdenLibros>(
                tooltip: 'Ordenar',
                initialValue: _orden,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                onSelected: (o) {
                  _orden = o;
                  _cargar();
                },
                itemBuilder: (_) => [
                  for (final o in OrdenLibros.values)
                    PopupMenuItem(value: o, child: Text(_nombreOrden(o))),
                ],
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: cs.surface,
                      shape: BoxShape.circle,
                      boxShadow: AppTheme.sombra(context)),
                  child: const Icon(Icons.sort_rounded, size: 22),
                ),
              ),
              const SizedBox(width: 8),
              _iconoBtn(Icons.add_rounded, () => abrirFormulario(context),
                  relleno: true, tooltip: 'Agregar libro'),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: TextField(
              controller: _buscador,
              onChanged: (_) => _cargar(),
              decoration: InputDecoration(
                hintText: 'Buscar por título o autor…',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _buscador.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _buscador.clear();
                          Nav.busqueda.value = '';
                          _cargar();
                        }),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
              ),
            ),
          ),
          // Filtros por estado
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _chip('Todos', _estado == null && !_soloFavoritos, () {
                  _estado = null;
                  _soloFavoritos = false;
                  _cargar();
                }),
                for (final e in EstadoLibro.todos)
                  _chip(EstadoLibro.etiqueta(e), _estado == e, () {
                    _estado = _estado == e ? null : e;
                    _cargar();
                  }),
                _chip('♥ Favoritos', _soloFavoritos, () {
                  _soloFavoritos = !_soloFavoritos;
                  _cargar();
                }),
              ],
            ),
          ),
          // Filtros por género
          if (_generos.isNotEmpty)
            SizedBox(
              height: 42,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  for (final g in _generos)
                    _chip(g, _genero == g, () {
                      _genero = _genero == g ? null : g;
                      _cargar();
                    }, suave: true),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 6),
            child: Text(
              '${_libros.length} ${_libros.length == 1 ? 'libro' : 'libros'} · ${_nombreOrden(_orden)}',
              style: TextStyle(fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.55)),
            ),
          ),
          Expanded(child: _contenido(hayFiltros)),
        ],
      ),
    );
  }

  Widget _contenido(bool hayFiltros) {
    if (!_repo.cargado && _repo.cargando) {
      return const Center(child: CircularProgressIndicator());
    }
    if (!_repo.cargado && _repo.error != null) {
      return ErrorConexion(mensaje: _repo.error!, onReintentar: _repo.cargar);
    }
    return RefreshIndicator(onRefresh: _recargar, child: _lista(hayFiltros));
  }

  Widget _lista(bool hayFiltros) {
    if (_libros.isEmpty) {
      // ListView para que también se pueda deslizar y recargar.
      return ListView(padding: const EdgeInsets.only(bottom: 120), children: [
        EstadoVacio(
        icono: hayFiltros ? Icons.search_off_rounded : Icons.auto_stories_rounded,
        titulo: hayFiltros ? 'Sin resultados' : 'Tu biblioteca está vacía',
        mensaje: hayFiltros
            ? 'No encontramos libros con esos filtros. Prueba con otra búsqueda.'
            : 'Agrega tu primer libro y empieza a construir tu colección.',
        accion: hayFiltros
            ? OutlinedButton(
                onPressed: () {
                  _buscador.clear();
                  _estado = null;
                  _genero = null;
                  _soloFavoritos = false;
                  _cargar();
                },
                child: const Text('Limpiar filtros'))
            : FilledButton.icon(
                onPressed: () => abrirFormulario(context),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Agregar libro')),
        ),
      ]);
    }

    if (_cuadricula) {
      return GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 22,
          crossAxisSpacing: 18,
          childAspectRatio: 0.58,
        ),
        itemCount: _libros.length,
        itemBuilder: (_, i) {
          final l = _libros[i];
          return LibroGridCard(
              libro: l,
              heroPrefix: 'grid',
              onTap: () => abrirDetalle(context, l, 'grid_${l.id}'));
        },
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
      itemCount: _libros.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (_, i) {
        final l = _libros[i];
        return LibroListTile(
            libro: l,
            heroPrefix: 'list',
            onTap: () => abrirDetalle(context, l, 'list_${l.id}'));
      },
    );
  }

  Widget _chip(String t, bool sel, VoidCallback onTap, {bool suave = false}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(t),
        selected: sel,
        showCheckmark: false,
        onSelected: (_) => onTap(),
        color: suave && !sel
            ? WidgetStatePropertyAll(
                Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.06))
            : null,
      ),
    );
  }

  Widget _iconoBtn(IconData i, VoidCallback onTap,
      {bool relleno = false, String? tooltip}) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: relleno ? cs.primary : cs.surface,
        shape: BoxShape.circle,
        boxShadow: AppTheme.sombra(context),
      ),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(i, color: relleno ? cs.onPrimary : null),
      ),
    );
  }
}
