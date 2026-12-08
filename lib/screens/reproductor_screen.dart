import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';

import '../models/audiolibro.dart';
import '../services/librivox_service.dart';
import '../widgets/componentes.dart';
import '../widgets/portada_libro.dart';

/// Nueva posición al adelantar o retroceder, sin salirse del capítulo.
Duration saltar(Duration posicion, Duration salto, Duration? total) {
  var destino = posicion + salto;
  if (destino < Duration.zero) destino = Duration.zero;
  if (total != null && destino > total) destino = total;
  return destino;
}

/// "3:07" o "1:02:09".
String reloj(Duration d) {
  String dos(int n) => n.toString().padLeft(2, '0');
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  return h > 0 ? '$h:${dos(m)}:${dos(s)}' : '$m:${dos(s)}';
}

/// Reproductor de un audiolibro: controles y lista de capítulos.
class ReproductorScreen extends StatefulWidget {
  final Audiolibro audiolibro;
  const ReproductorScreen({super.key, required this.audiolibro});

  @override
  State<ReproductorScreen> createState() => _ReproductorScreenState();
}

class _ReproductorScreenState extends State<ReproductorScreen> {
  static const _salto = Duration(seconds: 15);

  final _player = AudioPlayer();
  StreamSubscription<PlayerException>? _errores;
  Audiolibro? _libro; // con capítulos, cuando llega el detalle
  String? _error;
  double? _arrastre; // milisegundos mientras se mueve la barra

  @override
  void initState() {
    super.initState();
    _errores = _player.errorStream.listen((e) {
      debugPrint('Error de audio: ${e.code} ${e.message}');
      _fallo('No se pudo reproducir el audio. Revisa tu conexión.');
    });
    _preparar();
  }

  @override
  void dispose() {
    _errores?.cancel();
    _player.dispose();
    super.dispose();
  }

  void _fallo(String mensaje) {
    if (mounted) setState(() => _error = mensaje);
  }

  /// Pide los capítulos a LibriVox y arma la lista de reproducción.
  Future<void> _preparar() async {
    setState(() => _error = null);
    try {
      final libro =
          _libro ?? await LibrivoxService.instance.detalle(widget.audiolibro.id);
      if (!mounted) return;
      if (libro.capitulos.isEmpty) {
        _fallo('Este audiolibro no tiene capítulos disponibles.');
        return;
      }
      // Al reintentar se retoma el capítulo y la posición.
      final indice = _player.currentIndex ?? 0;
      final posicion = _player.position;
      setState(() => _libro = libro);
      await _player.setAudioSources(
        [for (final c in libro.capitulos) AudioSource.uri(Uri.parse(c.url))],
        initialIndex: indice,
        initialPosition: posicion,
      );
    } on PlayerInterruptedException {
      // Se cerró la pantalla o empezó otra carga: no es un error.
    } on PlayerException {
      _fallo('No se pudo cargar el audio. Revisa tu conexión.');
    } catch (e) {
      _fallo(e.toString());
    }
  }

  void _alternar(PlayerState estado) {
    if (estado.processingState == ProcessingState.completed) {
      _player.seek(Duration.zero, index: 0);
      _player.play();
    } else if (estado.playing) {
      _player.pause();
    } else {
      _player.play(); // sin await: termina cuando acaba la reproducción
    }
  }

  void _irACapitulo(int i) {
    _player.seek(Duration.zero, index: i);
    _player.play();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final suave = cs.onSurface.withValues(alpha: 0.6);
    final base = widget.audiolibro;
    final libro = _libro;
    final portada = (libro?.portadaUrl.isNotEmpty ?? false)
        ? libro!.portadaUrl
        : base.portadaUrl;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Escuchar'),
        // Iconos de la barra de estado legibles sobre el fondo del tema.
        systemOverlayStyle: Theme.of(context).brightness == Brightness.dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
      ),
      body: SafeArea(
        child: StreamBuilder<int?>(
          stream: _player.currentIndexStream,
          builder: (_, snap) {
            final indice = snap.data ?? 0;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Center(
                  child: SizedBox(
                    width: 190,
                    height: 190,
                    child: PortadaLibro(
                        url: portada, titulo: base.titulo, autor: base.autor, radio: 26),
                  ),
                ),
                const SizedBox(height: 20),
                Text(base.titulo, textAlign: TextAlign.center, style: tt.headlineSmall),
                const SizedBox(height: 4),
                Text(base.autor, textAlign: TextAlign.center, style: TextStyle(color: suave)),
                const SizedBox(height: 4),
                Text('${base.idiomaEtiqueta} · ${base.duracionTexto}',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: suave, fontSize: 12.5)),
                const SizedBox(height: 20),
                if (_error != null)
                  ErrorConexion(
                      titulo: 'Problema con el audio',
                      mensaje: _error!,
                      onReintentar: _preparar)
                else if (libro == null)
                  const Padding(
                      padding: EdgeInsets.all(32),
                      child: Center(child: CircularProgressIndicator()))
                else ...[
                  _controles(libro, indice),
                  const SizedBox(height: 24),
                  Text('Capítulos (${libro.capitulos.length})', style: tt.titleLarge),
                  const SizedBox(height: 10),
                  for (var i = 0; i < libro.capitulos.length; i++) ...[
                    TarjetaSuave(
                      radio: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      color: i == indice
                          ? Color.alphaBlend(cs.primary.withValues(alpha: 0.14), cs.surface)
                          : null,
                      onTap: () => _irACapitulo(i),
                      child: Row(children: [
                        SizedBox(
                          width: 30,
                          child: i == indice
                              ? Icon(Icons.graphic_eq_rounded, size: 20, color: cs.primary)
                              : Text('${i + 1}', style: TextStyle(color: suave)),
                        ),
                        Expanded(
                          child: Text(libro.capitulos[i].titulo,
                              maxLines: 2, overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: 8),
                        Text(reloj(libro.capitulos[i].duracion),
                            style: TextStyle(color: suave, fontSize: 12)),
                      ]),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _controles(Audiolibro libro, int indice) {
    final cs = Theme.of(context).colorScheme;
    final capitulo = libro.capitulos[indice.clamp(0, libro.capitulos.length - 1)];

    return TarjetaSuave(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 12),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(capitulo.titulo,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium),
        ),
        // Barra de progreso del capítulo.
        StreamBuilder<Duration>(
          stream: _player.positionStream,
          builder: (_, snap) {
            final total = _player.duration ?? capitulo.duracion;
            final max = total.inMilliseconds.toDouble();
            final valor = (_arrastre ?? (snap.data ?? Duration.zero).inMilliseconds.toDouble())
                .clamp(0.0, max);
            return Column(children: [
              Slider(
                value: valor,
                max: max,
                onChanged: max <= 0 ? null : (v) => setState(() => _arrastre = v),
                onChangeEnd: (v) async {
                  await _player.seek(Duration(milliseconds: v.round()));
                  if (mounted) setState(() => _arrastre = null);
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(reloj(Duration(milliseconds: valor.round())),
                        style: const TextStyle(fontSize: 12)),
                    Text(reloj(total), style: const TextStyle(fontSize: 12)),
                  ],
                ),
              ),
            ]);
          },
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(
              tooltip: 'Capítulo anterior',
              onPressed: indice > 0 ? () => _irACapitulo(indice - 1) : null,
              icon: const Icon(Icons.skip_previous_rounded),
            ),
            _botonSalto('Retroceder 15 segundos', Icons.fast_rewind_rounded, -_salto),
            const SizedBox(width: 6),
            StreamBuilder<PlayerState>(
              stream: _player.playerStateStream,
              builder: (_, snap) {
                final estado = snap.data ?? _player.playerState;
                final proceso = estado.processingState;
                final cargando = proceso == ProcessingState.loading ||
                    proceso == ProcessingState.buffering;
                final sonando = estado.playing && proceso != ProcessingState.completed;
                return IconButton.filled(
                  tooltip: sonando ? 'Pausar' : 'Reproducir',
                  iconSize: 38,
                  style: IconButton.styleFrom(
                      backgroundColor: cs.primary, foregroundColor: cs.onPrimary),
                  onPressed: () => _alternar(estado),
                  icon: cargando
                      ? SizedBox(
                          width: 38,
                          height: 38,
                          child: Padding(
                            padding: const EdgeInsets.all(7),
                            child: CircularProgressIndicator(
                                strokeWidth: 2.5, color: cs.onPrimary),
                          ),
                        )
                      : Icon(sonando ? Icons.pause_rounded : Icons.play_arrow_rounded),
                );
              },
            ),
            const SizedBox(width: 6),
            _botonSalto('Adelantar 15 segundos', Icons.fast_forward_rounded, _salto),
            IconButton(
              tooltip: 'Capítulo siguiente',
              onPressed: indice < libro.capitulos.length - 1
                  ? () => _irACapitulo(indice + 1)
                  : null,
              icon: const Icon(Icons.skip_next_rounded),
            ),
          ]),
        ),
      ]),
    );
  }

  Widget _botonSalto(String ayuda, IconData icono, Duration salto) {
    return Tooltip(
      message: ayuda,
      child: TextButton(
        onPressed: () => _player.seek(saltar(_player.position, salto, _player.duration)),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icono, size: 28),
          const Text('15 s', style: TextStyle(fontSize: 10)),
        ]),
      ),
    );
  }
}
