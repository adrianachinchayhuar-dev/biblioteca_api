import 'package:flutter/material.dart';

import '../services/libro_repository.dart';
import '../widgets/componentes.dart';
import '../widgets/estante.dart';
import 'navegacion.dart';

/// "Mi estante": los libros como lomos sobre repisas de madera.
class EstanteScreen extends StatefulWidget {
  const EstanteScreen({super.key});

  @override
  State<EstanteScreen> createState() => _EstanteScreenState();
}

class _EstanteScreenState extends State<EstanteScreen> {
  final _repo = LibroRepository.instance;
  AgrupacionEstante _por = AgrupacionEstante.estado;

  static const _nombres = {
    AgrupacionEstante.estado: 'Estado',
    AgrupacionEstante.genero: 'Género',
    AgrupacionEstante.calificacion: 'Calificación',
  };

  @override
  void initState() {
    super.initState();
    _repo.addListener(_refrescar);
  }

  @override
  void dispose() {
    _repo.removeListener(_refrescar);
    super.dispose();
  }

  void _refrescar() {
    if (mounted) setState(() {});
  }

  Future<void> _recargar() async {
    await _repo.cargar();
    if (!mounted) return;
    if (_repo.error != null) {
      mostrarMensaje(context, _repo.error!, error: true);
    } else {
      mostrarMensaje(context, 'Estante actualizado');
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final suave = cs.onSurface.withValues(alpha: 0.6);

    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: _recargar,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
          children: [
            Text('Mi estante', style: tt.headlineMedium),
            const SizedBox(height: 4),
            Text('Toca un lomo para sacar el libro', style: TextStyle(color: suave)),
            const SizedBox(height: 16),
            Wrap(spacing: 8, runSpacing: 6, children: [
              for (final a in AgrupacionEstante.values)
                ChoiceChip(
                  label: Text(_nombres[a]!),
                  selected: _por == a,
                  showCheckmark: false,
                  onSelected: (_) => setState(() => _por = a),
                ),
            ]),
            const SizedBox(height: 8),
            ..._contenido(),
          ],
        ),
      ),
    );
  }

  List<Widget> _contenido() {
    if (!_repo.cargado && _repo.cargando) {
      return const [
        Padding(padding: EdgeInsets.all(60), child: Center(child: CircularProgressIndicator())),
      ];
    }
    if (!_repo.cargado && _repo.error != null) {
      return [ErrorConexion(mensaje: _repo.error!, onReintentar: _repo.cargar)];
    }
    final libros = _repo.filtrar(orden: OrdenLibros.titulo);
    if (libros.isEmpty) {
      return [
        EstadoVacio(
          icono: Icons.shelves,
          titulo: 'Tu estante está vacío',
          mensaje: 'Agrega un libro para colocarlo en la repisa.',
          accion: FilledButton.icon(
            onPressed: () => abrirFormulario(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Agregar libro'),
          ),
        ),
      ];
    }

    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return [
      for (final r in agruparEnRepisas(libros, _por)) ...[
        const SizedBox(height: 18),
        Row(children: [
          Expanded(
            child: Text(r.nombre,
                maxLines: 1, overflow: TextOverflow.ellipsis, style: tt.titleLarge),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: cs.secondary.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text('${r.libros.length} ${r.libros.length == 1 ? 'libro' : 'libros'}',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
          ),
        ]),
        const SizedBox(height: 10),
        RepisaMadera(
          // Al cambiar de agrupación, cada repisa empieza desde la izquierda.
          key: ValueKey('${_por.name}_${r.nombre}'),
          libros: r.libros,
          prefijo: 'estante',
          onAbrir: (l, tag) => abrirDetalle(context, l, tag),
        ),
      ],
    ];
  }
}
