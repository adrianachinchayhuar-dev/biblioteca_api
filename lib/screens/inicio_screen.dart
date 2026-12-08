import 'package:flutter/material.dart';

import '../services/libro_repository.dart';
import '../models/libro.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes.dart';
import '../widgets/portada_libro.dart';
import 'navegacion.dart';

/// Pantalla de inicio: saludo, buscador, libro en curso, carrusel y resumen.
class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  final _repo = LibroRepository.instance;
  final _buscador = TextEditingController();

  bool _verRecomendados = true;

  List<Libro> get _todos => _repo.filtrar();

  @override
  void initState() {
    super.initState();
    _repo.addListener(_refrescar); // refresca al cambiar los datos
  }

  @override
  void dispose() {
    _repo.removeListener(_refrescar);
    _buscador.dispose();
    super.dispose();
  }

  void _refrescar() {
    if (mounted) setState(() {});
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

  String get _saludo {
    final h = DateTime.now().hour;
    if (h < 12) return 'Buenos días 👋';
    if (h < 19) return 'Buenas tardes 👋';
    return 'Buenas noches 👋';
  }

  void _buscar(String q) {
    Nav.busqueda.value = q;
    Nav.tab.value = 1;
    _buscador.clear();
    FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final todos = _todos;
    final leyendo = todos.where((l) => l.estado == EstadoLibro.leyendo).toList();
    final actual = leyendo.isEmpty ? null : leyendo.first;
    final carrusel = _verRecomendados
        ? todos.where((l) => l.estado == EstadoLibro.quieroLeer).toList()
        : todos.take(10).toList();

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _recargar,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
          children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_saludo,
                      style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6), fontSize: 14)),
                  const SizedBox(height: 4),
                  Text('Tu biblioteca', style: tt.headlineMedium),
                ]),
              ),
              Container(
                decoration: BoxDecoration(
                  color: cs.primary,
                  shape: BoxShape.circle,
                  boxShadow: AppTheme.sombra(context),
                ),
                child: IconButton(
                  tooltip: 'Agregar libro',
                  icon: Icon(Icons.add_rounded, color: cs.onPrimary),
                  onPressed: () => abrirFormulario(context),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            TextField(
              controller: _buscador,
              textInputAction: TextInputAction.search,
              onSubmitted: _buscar,
              decoration: InputDecoration(
                hintText: 'Buscar título o autor…',
                prefixIcon: const Icon(Icons.search_rounded),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide(color: cs.primary, width: 1.4)),
              ),
            ),
            const SizedBox(height: 22),
            if (!_repo.cargado && _repo.cargando)
              const Padding(
                  padding: EdgeInsets.all(60),
                  child: Center(
                      child: Column(children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Cargando tu biblioteca…'),
                  ])))
            else if (!_repo.cargado && _repo.error != null)
              ErrorConexion(mensaje: _repo.error!, onReintentar: _repo.cargar)
            else ...[
              _tarjetaDestacada(actual),
              const SizedBox(height: 28),
              Text('Para ti', style: tt.titleLarge),
              const SizedBox(height: 10),
              Wrap(spacing: 6, runSpacing: 6, children: [
                ChoiceChip(
                  label: const Text('Recomendados'),
                  selected: _verRecomendados,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _verRecomendados = true),
                ),
                ChoiceChip(
                  label: const Text('Recientes'),
                  selected: !_verRecomendados,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _verRecomendados = false),
                ),
              ]),
              const SizedBox(height: 14),
              SizedBox(
                height: 232,
                child: carrusel.isEmpty
                    ? Center(
                        child: Text('Nada por aquí todavía',
                            style: TextStyle(color: cs.onSurface.withValues(alpha: 0.5))))
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        clipBehavior: Clip.none,
                        itemCount: carrusel.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 14),
                        itemBuilder: (_, i) {
                          final l = carrusel[i];
                          return SizedBox(
                            width: 125,
                            child: LibroGridCard(
                              libro: l,
                              heroPrefix: 'inicio',
                              onTap: () => abrirDetalle(context, l, 'inicio_${l.id}'),
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 28),
              Text('Resumen', style: tt.titleLarge),
              const SizedBox(height: 14),
              _resumen(todos),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tarjetaDestacada(Libro? l) {
    final cs = Theme.of(context).colorScheme;
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final fondo = oscuro ? AppColors.tarjetaOscura : AppColors.oliva;
    final fg = oscuro ? AppColors.textoClaro : Colors.white;

    if (l == null) {
      return TarjetaSuave(
        padding: const EdgeInsets.all(22),
        child: Row(children: [
          Icon(Icons.auto_stories_rounded, size: 40, color: cs.secondary),
          const SizedBox(width: 16),
          Expanded(
            child: Text('No estás leyendo nada ahora. ¡Elige tu próximo libro!',
                style: Theme.of(context).textTheme.titleMedium),
          ),
        ]),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(28),
        boxShadow: AppTheme.sombra(context),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(28),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => abrirDetalle(context, l, 'destacado_${l.id}'),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(children: [
              SizedBox(
                width: 104,
                height: 156,
                child: PortadaLibro(
                  url: l.portadaUrl,
                  titulo: l.titulo,
                  autor: l.autor,
                  radio: 18,
                  heroTag: 'destacado_${l.id}',
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('SIGUES LEYENDO',
                      style: TextStyle(
                          fontSize: 11,
                          letterSpacing: 1.6,
                          fontWeight: FontWeight.w600,
                          color: AppColors.dorado)),
                  const SizedBox(height: 8),
                  Text(l.titulo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: fg, fontSize: 20)),
                  const SizedBox(height: 4),
                  Text(l.autor,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: fg.withValues(alpha: 0.7), fontSize: 13)),
                  const SizedBox(height: 18),
                  BarraProgreso(
                      valor: l.progreso,
                      alto: 8,
                      color: AppColors.dorado,
                      fondo: fg.withValues(alpha: 0.18)),
                  const SizedBox(height: 8),
                  Text(
                    l.paginasTotal > 0
                        ? 'Pág. ${l.paginaActual} de ${l.paginasTotal} · ${(l.progreso * 100).round()}%'
                        : 'En progreso',
                    style: TextStyle(color: fg.withValues(alpha: 0.75), fontSize: 12),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _resumen(List<Libro> todos) {
    int c(String e) => todos.where((l) => l.estado == e).length;
    final items = [
      ('Total', todos.length, Icons.collections_bookmark_rounded),
      ('Leídos', c(EstadoLibro.leido), Icons.check_circle_rounded),
      ('Leyendo', c(EstadoLibro.leyendo), Icons.menu_book_rounded),
      ('Pendientes', c(EstadoLibro.quieroLeer), Icons.bookmark_rounded),
    ];
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: TarjetaSuave(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
              radio: 22,
              child: Column(children: [
                Icon(items[i].$3, size: 22, color: Theme.of(context).colorScheme.secondary),
                const SizedBox(height: 8),
                Text('${items[i].$2}', style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(items[i].$1,
                      maxLines: 1,
                      style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.6))),
                ),
              ]),
            ),
          ),
        ],
      ],
    );
  }
}
