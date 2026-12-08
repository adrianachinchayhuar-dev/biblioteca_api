import 'dart:async';

import 'package:flutter/material.dart';

import '../models/audiolibro.dart';
import '../services/librivox_service.dart';
import '../widgets/componentes.dart';
import '../widgets/portada_libro.dart';
import 'reproductor_screen.dart';

/// "Escuchar": audiolibros gratuitos de LibriVox.
class EscucharScreen extends StatefulWidget {
  final LibrivoxService? servicio;
  const EscucharScreen({super.key, this.servicio});

  @override
  State<EscucharScreen> createState() => _EscucharScreenState();
}

class _EscucharScreenState extends State<EscucharScreen> {
  late final LibrivoxService _api = widget.servicio ?? LibrivoxService.instance;
  final _buscador = TextEditingController();
  Timer? _espera;

  final List<Audiolibro> _libros = [];
  bool _soloEspanol = false;
  bool _cargando = false;
  bool _hayMas = true;
  int _offset = 0;
  String? _error;
  int _consulta = 0; // descarta respuestas de búsquedas anteriores

  @override
  void initState() {
    super.initState();
    _nuevaBusqueda();
  }

  @override
  void dispose() {
    _espera?.cancel();
    _buscador.dispose();
    super.dispose();
  }

  void _nuevaBusqueda() {
    _espera?.cancel();
    _consulta++;
    _libros.clear();
    _offset = 0;
    _hayMas = true;
    _cargando = false;
    _cargarMas();
  }

  Future<void> _cargarMas() async {
    if (_cargando) return;
    final consulta = _consulta;
    final texto = _buscador.text;
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      // En español hay pocos libros por tramo: se revisan varios y se van
      // mostrando según llegan.
      var nuevos = 0;
      var tramos = 0;
      do {
        final p = await _api.buscar(
            texto: texto, soloEspanol: _soloEspanol, offset: _offset);
        if (!mounted || consulta != _consulta) return;
        setState(() {
          _libros.addAll(p.libros);
          _offset = p.siguiente;
          _hayMas = p.hayMas;
        });
        nuevos += p.libros.length;
        tramos++;
      } while (_soloEspanol && _hayMas && nuevos < 10 && tramos < 5);
    } catch (e) {
      if (!mounted || consulta != _consulta) return;
      setState(() => _error = e.toString());
    }
    if (mounted && consulta == _consulta) setState(() => _cargando = false);
  }

  void _alEscribir(String _) {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 700), _nuevaBusqueda);
    setState(() {}); // muestra u oculta el botón de borrar
  }

  void _abrir(Audiolibro a) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => ReproductorScreen(audiolibro: a)));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final suave = cs.onSurface.withValues(alpha: 0.6);
    final borde = OutlineInputBorder(
        borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
        children: [
          Text('Escuchar', style: tt.headlineMedium),
          const SizedBox(height: 4),
          Text('Audiolibros gratuitos de LibriVox', style: TextStyle(color: suave)),
          const SizedBox(height: 16),
          TextField(
            controller: _buscador,
            textInputAction: TextInputAction.search,
            onChanged: _alEscribir,
            onSubmitted: (_) => _nuevaBusqueda(),
            decoration: InputDecoration(
              hintText: 'Buscar por título…',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _buscador.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Borrar búsqueda',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _buscador.clear();
                        _nuevaBusqueda();
                      }),
              border: borde,
              enabledBorder: borde,
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: ChoiceChip(
              label: const Text('Solo en español'),
              selected: _soloEspanol,
              showCheckmark: false,
              onSelected: (v) {
                _soloEspanol = v;
                _nuevaBusqueda();
              },
            ),
          ),
          const SizedBox(height: 14),
          for (final a in _libros) ...[
            _TarjetaAudiolibro(
                key: ValueKey(a.id), libro: a, servicio: _api, onTap: () => _abrir(a)),
            const SizedBox(height: 12),
          ],
          ..._pie(),
        ],
      ),
    );
  }

  /// Carga, error, vacío o botón para pedir más.
  List<Widget> _pie() {
    if (_cargando) {
      return const [
        Padding(
          padding: EdgeInsets.all(28),
          child: Column(children: [
            CircularProgressIndicator(),
            SizedBox(height: 14),
            Text('Consultando LibriVox… puede tardar unos segundos',
                textAlign: TextAlign.center),
          ]),
        ),
      ];
    }
    if (_error != null) {
      return [
        ErrorConexion(
            titulo: 'No pudimos cargar los audiolibros',
            mensaje: _error!,
            onReintentar: _cargarMas),
      ];
    }
    return [
      if (_libros.isEmpty)
        EstadoVacio(
          icono: Icons.headphones_rounded,
          titulo: _hayMas ? 'Aún sin resultados' : 'Sin resultados',
          mensaje: _hayMas
              ? 'Todavía queda catálogo por revisar.'
              : 'LibriVox busca por el comienzo del título. Prueba con otras palabras.',
        ),
      if (_hayMas)
        Center(
          child: OutlinedButton.icon(
            onPressed: _cargarMas,
            icon: const Icon(Icons.expand_more_rounded),
            label: const Text('Cargar más'),
          ),
        ),
    ];
  }
}

class _TarjetaAudiolibro extends StatefulWidget {
  final Audiolibro libro;
  final LibrivoxService servicio;
  final VoidCallback onTap;
  const _TarjetaAudiolibro(
      {super.key, required this.libro, required this.servicio, required this.onTap});

  @override
  State<_TarjetaAudiolibro> createState() => _TarjetaAudiolibroState();
}

class _TarjetaAudiolibroState extends State<_TarjetaAudiolibro> {
  late String _portada = widget.libro.portadaUrl;

  @override
  void initState() {
    super.initState();
    if (_portada.isEmpty) _buscarPortada();
  }

  /// Solo se pide para las tarjetas que llegan a verse en pantalla.
  Future<void> _buscarPortada() async {
    final url = await widget.servicio.portada(widget.libro.id);
    if (mounted && url.isNotEmpty) setState(() => _portada = url);
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.libro;
    final cs = Theme.of(context).colorScheme;
    final suave = cs.onSurface.withValues(alpha: 0.6);
    return TarjetaSuave(
      onTap: widget.onTap,
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        SizedBox(
          width: 72,
          height: 72,
          child: PortadaLibro(url: _portada, titulo: a.titulo, autor: '', radio: 14),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.titulo,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(a.autor,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: suave)),
            const SizedBox(height: 6),
            Text('${a.idiomaEtiqueta} · ${a.duracionTexto}',
                style: TextStyle(fontSize: 12, color: suave, fontWeight: FontWeight.w600)),
          ]),
        ),
        Icon(Icons.play_circle_fill_rounded, size: 32, color: cs.primary),
      ]),
    );
  }
}
