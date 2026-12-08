import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/libro.dart';
import '../services/color_portada_service.dart';
import '../theme/app_theme.dart';

/// Criterio para repartir los libros en repisas.
enum AgrupacionEstante { estado, genero, calificacion }

/// Una repisa: su nombre y los libros que contiene.
typedef Repisa = ({String nombre, List<Libro> libros});

/// Reparte los libros en repisas según [por].
List<Repisa> agruparEnRepisas(List<Libro> libros, AgrupacionEstante por) {
  List<Libro> donde(bool Function(Libro) f) => libros.where(f).toList();
  switch (por) {
    case AgrupacionEstante.estado:
      // Los tres estados siempre aparecen, aunque estén vacíos.
      return [
        for (final e in EstadoLibro.todos)
          (nombre: EstadoLibro.etiqueta(e), libros: donde((l) => l.estado == e)),
      ];
    case AgrupacionEstante.genero:
      final generos = {for (final l in libros) l.genero}.toList()
        ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
      return [for (final g in generos) (nombre: g, libros: donde((l) => l.genero == g))];
    case AgrupacionEstante.calificacion:
      return [
        for (var c = 5; c >= 0; c--)
          if (libros.any((l) => l.calificacion == c))
            (
              nombre: c == 0 ? 'Sin calificar' : '★' * c,
              libros: donde((l) => l.calificacion == c),
            ),
      ];
  }
}

/// Medidas del lomo: a más páginas, más ancho y un poco más alto. Una pequeña
/// variación fija por libro evita que todos se vean iguales.
Size medidasLomo(Libro libro) {
  final paginas = libro.paginasTotal <= 0 ? 300 : libro.paginasTotal;
  final p = ((paginas - 80) / 720).clamp(0.0, 1.0);
  final semilla = (libro.id ?? libro.titulo).codeUnits.fold(7, (a, c) => a * 31 + c) & 0xffff;
  return Size(32 + p * 24, 150 + p * 26 + (semilla % 15));
}

/// Alto máximo de un lomo y espacio libre encima para poder sacarlo.
const double _altoMaximoLomo = 190;
const double _aireSuperior = 34;
const double _altoTabla = 26;

/// Repisa de madera con sus lomos (se desliza en horizontal si no caben).
class RepisaMadera extends StatelessWidget {
  final List<Libro> libros;
  /// Abre el libro; el lomo vuelve a la repisa cuando el Future termina.
  final Future<void> Function(Libro libro, String heroTag) onAbrir;
  final String prefijo;

  const RepisaMadera({
    super.key,
    required this.libros,
    required this.prefijo,
    required this.onAbrir,
  });

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    const alto = _altoMaximoLomo + _aireSuperior;

    return Container(
      height: alto + _altoTabla,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: AppTheme.sombra(context),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: CustomPaint(
          painter: _MaderaPainter(oscuro: oscuro, altoTabla: _altoTabla),
          child: Padding(
            padding: const EdgeInsets.only(bottom: _altoTabla - 4),
            child: libros.isEmpty
                ? const Center(
                    child: Text('Repisa vacía',
                        style: TextStyle(color: Colors.white70, fontStyle: FontStyle.italic)),
                  )
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    itemCount: libros.length,
                    itemBuilder: (_, i) {
                      final l = libros[i];
                      final tag = '${prefijo}_${l.id}';
                      return Align(
                        key: ValueKey(l.id),
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 1.5),
                          child: LomoLibro(
                              libro: l, heroTag: tag, onAbrir: () => onAbrir(l, tag)),
                        ),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

/// Lomo vertical de un libro. Al tocarlo se "saca" de la repisa.
class LomoLibro extends StatefulWidget {
  final Libro libro;
  final String heroTag;

  /// Se llama cuando el libro ya salió; al terminar, vuelve a su sitio.
  final Future<void> Function() onAbrir;

  const LomoLibro(
      {super.key, required this.libro, required this.heroTag, required this.onAbrir});

  @override
  State<LomoLibro> createState() => _LomoLibroState();
}

class _LomoLibroState extends State<LomoLibro> with SingleTickerProviderStateMixin {
  late final AnimationController _sacar =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 360));
  Color? _color;
  bool _abriendo = false;

  @override
  void initState() {
    super.initState();
    _cargarColor();
  }

  @override
  void didUpdateWidget(LomoLibro anterior) {
    super.didUpdateWidget(anterior);
    if (anterior.libro.portadaUrl != widget.libro.portadaUrl) _cargarColor();
  }

  @override
  void dispose() {
    _sacar.dispose();
    super.dispose();
  }

  Future<void> _cargarColor() async {
    final url = widget.libro.portadaUrl;
    _color = ColorPortadaService.instance.enCache(url);
    if (_color != null) return;
    final c = await ColorPortadaService.instance.obtener(url);
    if (mounted && c != null && url == widget.libro.portadaUrl) setState(() => _color = c);
  }

  /// Color de cuero/tela mientras no hay color de portada.
  Color get _respaldo {
    const tonos = [
      AppColors.oliva,
      Color(0xFF7A3E32),
      Color(0xFF2F4A5C),
      Color(0xFF8A6A3B),
      Color(0xFF5B4560),
      Color(0xFF3F5E4E),
    ];
    final h = widget.libro.titulo.codeUnits.fold(0, (a, c) => a + c);
    return tonos[h % tonos.length];
  }

  Future<void> _tocar() async {
    if (_abriendo) return;
    _abriendo = true;
    await _sacar.forward();
    if (!mounted) return;
    await widget.onAbrir();
    if (!mounted) return;
    await _sacar.reverse();
    _abriendo = false;
  }

  @override
  Widget build(BuildContext context) {
    final medidas = medidasLomo(widget.libro);
    final color = _color ?? _respaldo;
    final claro = ThemeData.estimateBrightnessForColor(color) == Brightness.light;
    final tinta = claro ? AppColors.texto : Colors.white;
    final dorado = claro ? const Color(0xFF7A5C22) : AppColors.dorado;
    Color sombra(double t) => Color.lerp(color, Colors.black, t)!;

    final lomo = Container(
      width: medidas.width,
      height: medidas.height,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.vertical(
            top: Radius.circular(5), bottom: Radius.circular(2)),
        // Degradado horizontal: simula el lomo redondeado.
        gradient: LinearGradient(
          colors: [sombra(0.35), color, Color.lerp(color, Colors.white, 0.12)!, sombra(0.28)],
          stops: const [0, 0.22, 0.55, 1],
        ),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withValues(alpha: 0.35),
              blurRadius: 4,
              offset: const Offset(2, 0)),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: Column(children: [
          const SizedBox(height: 9),
          Container(height: 2, color: dorado),
          const SizedBox(height: 2),
          Container(height: 1, color: dorado),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
              child: RotatedBox(
                quarterTurns: 1,
                child: Center(
                  child: Text(
                    widget.libro.titulo,
                    maxLines: medidas.width >= 42 ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: GoogleFonts.playfairDisplay(
                        color: tinta, fontSize: 12.5, fontWeight: FontWeight.w700, height: 1.1),
                  ),
                ),
              ),
            ),
          ),
          Container(height: 1, color: dorado),
          const SizedBox(height: 2),
          Container(height: 2, color: dorado),
          const SizedBox(height: 10),
        ]),
      ),
    );

    return Semantics(
      button: true,
      label: '${widget.libro.titulo}, de ${widget.libro.autor}',
      child: GestureDetector(
        onTap: _tocar,
        child: AnimatedBuilder(
          animation: _sacar,
          builder: (_, child) {
            final t = Curves.easeOutBack.transform(_sacar.value);
            // El libro sube, se acerca y se inclina hacia el lector.
            return Transform(
              alignment: Alignment.bottomCenter,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0015)
                ..translateByDouble(0, -22 * t, 0, 1)
                ..rotateZ(-math.pi / 40 * t)
                ..scaleByDouble(1 + 0.07 * t, 1 + 0.07 * t, 1, 1),
              child: child,
            );
          },
          child: Hero(tag: widget.heroTag, child: lomo),
        ),
      ),
    );
  }
}

/// Fondo de tablones y repisa delantera con vetas.
class _MaderaPainter extends CustomPainter {
  final bool oscuro;
  final double altoTabla;
  const _MaderaPainter({required this.oscuro, required this.altoTabla});

  @override
  void paint(Canvas canvas, Size size) {
    Color tono(int claro, int noche) => Color(oscuro ? noche : claro);
    final rnd = math.Random(11); // semilla fija: las vetas no "bailan"

    void vetas(Rect r, int cuantas, double alfa) {
      canvas.save();
      canvas.clipRect(r);
      for (var i = 0; i < cuantas; i++) {
        final y = r.top + rnd.nextDouble() * r.height;
        final onda = 1 + rnd.nextDouble() * 3;
        final camino = Path()..moveTo(r.left, y);
        for (var x = r.left; x < r.right; x += 70) {
          camino.quadraticBezierTo(
              x + 35, y + (rnd.nextBool() ? onda : -onda), x + 70, y);
        }
        canvas.drawPath(
          camino,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 0.6 + rnd.nextDouble() * 1.2
            ..color = (rnd.nextInt(4) == 0 ? Colors.white : Colors.black)
                .withValues(alpha: alfa),
        );
      }
      canvas.restore();
    }

    // Pared del fondo del mueble.
    final fondo = Rect.fromLTWH(0, 0, size.width, size.height - altoTabla);
    canvas.drawRect(
      fondo,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tono(0xFF5A3A22, 0xFF241710), tono(0xFF7A5233, 0xFF3A2619)],
        ).createShader(fondo),
    );
    vetas(fondo, 40, 0.12);
    for (var x = 92.0; x < size.width; x += 92) {
      canvas.drawRect(Rect.fromLTWH(x, 0, 1.5, fondo.height),
          Paint()..color = Colors.black.withValues(alpha: 0.18));
    }

    // Cara superior de la tabla (donde se apoyan los libros) y canto frontal.
    final arriba = Rect.fromLTWH(0, fondo.bottom - 6, size.width, 10);
    canvas.drawRect(arriba, Paint()..color = tono(0xFFC08B57, 0xFF6E4A2E));
    vetas(arriba, 8, 0.14);

    final canto = Rect.fromLTWH(0, arriba.bottom, size.width, size.height - arriba.bottom);
    canvas.drawRect(
      canto,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tono(0xFFA56E40, 0xFF5A3A22), tono(0xFF6B4226, 0xFF321F12)],
        ).createShader(canto),
    );
    vetas(canto, 14, 0.18);
    canvas.drawRect(Rect.fromLTWH(0, canto.top, size.width, 1.2),
        Paint()..color = Colors.white.withValues(alpha: 0.28));
  }

  @override
  bool shouldRepaint(_MaderaPainter anterior) => anterior.oscuro != oscuro;
}
