import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../services/libro_repository.dart';
import '../models/libro.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import '../widgets/componentes.dart';

/// Perfil y estadísticas: meta anual, gráficos y modo oscuro.
class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});

  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  final _repo = LibroRepository.instance;
  final _ajustes = SettingsService.instance;

  int _total = 0;
  Map<String, int> _porEstado = {};
  Map<String, int> _porGenero = {};

  @override
  void initState() {
    super.initState();
    _cargar();
    _repo.addListener(_cargar);
  }

  @override
  void dispose() {
    _repo.removeListener(_cargar);
    super.dispose();
  }

  /// Estadísticas calculadas sobre la lista descargada de la API.
  void _cargar() {
    final t = _repo.total;
    final e = _repo.conteoPorEstado();
    final g = _repo.conteoPorGenero();
    if (!mounted) return;
    setState(() {
      _total = t;
      _porEstado = e;
      _porGenero = g;
    });
  }

  Future<void> _editarMeta() async {
    // El controller vive dentro del diálogo (StatefulWidget) y se libera allí;
    // antes se destruía mientras el diálogo aún se animaba al cerrarse.
    final nueva = await showDialog<int>(
      context: context,
      builder: (_) => _MetaDialog(inicial: _ajustes.metaAnual.value),
    );
    if (!mounted) return;
    if (nueva != null) await _ajustes.setMeta(nueva);
  }

  Color _colorEstado(String e) => switch (e) {
        EstadoLibro.leido => AppColors.salvia,
        EstadoLibro.leyendo => AppColors.dorado,
        _ => const Color(0xFF9B8F7E),
      };

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final suave = cs.onSurface.withValues(alpha: 0.6);
    final leidos = _porEstado[EstadoLibro.leido] ?? 0;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 120),
        children: [
          Text('Perfil', style: tt.headlineMedium),
          const SizedBox(height: 4),
          Text('Tus estadísticas de lectura', style: TextStyle(color: suave)),
          if (_repo.cargando) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (_repo.error != null) ...[
            const SizedBox(height: 12),
            TarjetaSuave(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(children: [
                const Icon(Icons.cloud_off_rounded, color: Color(0xFFB5524B)),
                const SizedBox(width: 12),
                Expanded(child: Text(_repo.error!, style: TextStyle(color: suave))),
                TextButton(onPressed: _repo.cargar, child: const Text('Reintentar')),
              ]),
            ),
          ],
          const SizedBox(height: 20),

          // ── Meta anual con anillo de progreso ──
          ValueListenableBuilder<int>(
            valueListenable: _ajustes.metaAnual,
            builder: (_, meta, _) {
              final p = meta == 0 ? 0.0 : (leidos / meta).clamp(0.0, 1.0);
              return TarjetaSuave(
                padding: const EdgeInsets.all(22),
                child: Row(children: [
                  SizedBox(
                    width: 112,
                    height: 112,
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: p),
                      duration: const Duration(milliseconds: 900),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, _) => CustomPaint(
                        painter: _AnilloPainter(
                          progreso: v,
                          color: cs.primary == AppColors.oliva ? AppColors.oliva : AppColors.dorado,
                          fondo: cs.onSurface.withValues(alpha: 0.1),
                        ),
                        child: Center(
                          child: Text('${(v * 100).round()}%', style: tt.titleLarge),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 22),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Meta ${DateTime.now().year}', style: tt.titleMedium),
                      const SizedBox(height: 6),
                      Text('$leidos de $meta libros leídos',
                          style: TextStyle(color: suave, fontSize: 13.5)),
                      const SizedBox(height: 12),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          onPressed: _editarMeta,
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Editar meta'),
                        ),
                      ),
                    ]),
                  ),
                ]),
              );
            },
          ),
          const SizedBox(height: 18),

          // ── Libros por estado ──
          TarjetaSuave(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Por estado', style: tt.titleMedium),
              const SizedBox(height: 16),
              Row(children: [
                SizedBox(
                  width: 120,
                  height: 120,
                  child: _total == 0
                      ? Center(child: Text('Sin datos', style: TextStyle(color: suave)))
                      : PieChart(PieChartData(
                          sectionsSpace: 3,
                          centerSpaceRadius: 34,
                          sections: [
                            for (final e in EstadoLibro.todos)
                              if ((_porEstado[e] ?? 0) > 0)
                                PieChartSectionData(
                                  value: _porEstado[e]!.toDouble(),
                                  color: _colorEstado(e),
                                  radius: 22,
                                  showTitle: false,
                                ),
                          ],
                        )),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(children: [
                    for (final e in EstadoLibro.todos)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(children: [
                          Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                  color: _colorEstado(e), shape: BoxShape.circle)),
                          const SizedBox(width: 10),
                          Expanded(child: Text(EstadoLibro.etiqueta(e))),
                          Text('${_porEstado[e] ?? 0}',
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                        ]),
                      ),
                  ]),
                ),
              ]),
            ]),
          ),
          const SizedBox(height: 18),

          // ── Libros por género ──
          TarjetaSuave(
            padding: const EdgeInsets.all(22),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Por género', style: tt.titleMedium),
              const SizedBox(height: 14),
              if (_porGenero.isEmpty)
                Text('Aún no hay libros.', style: TextStyle(color: suave))
              else
                for (final g in _porGenero.entries.take(8))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(children: [
                        Expanded(
                            child: Text(g.key,
                                maxLines: 1, overflow: TextOverflow.ellipsis)),
                        Text('${g.value}',
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ]),
                      const SizedBox(height: 6),
                      BarraProgreso(
                        valor: g.value / _porGenero.values.reduce(math.max),
                        alto: 8,
                        color: cs.secondary,
                      ),
                    ]),
                  ),
            ]),
          ),
          const SizedBox(height: 18),

          // ── Modo oscuro ──
          TarjetaSuave(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 8),
            child: ValueListenableBuilder<ThemeMode>(
              valueListenable: _ajustes.themeMode,
              builder: (_, modo, _) => SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: Icon(
                    modo == ThemeMode.dark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                    color: AppColors.dorado),
                title: const Text('Modo oscuro'),
                subtitle: const Text('Cuida tus ojos al leer de noche'),
                value: modo == ThemeMode.dark,
                onChanged: _ajustes.setOscuro,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dibuja el anillo de progreso de la meta anual.
class _AnilloPainter extends CustomPainter {
  final double progreso;
  final Color color;
  final Color fondo;
  _AnilloPainter({required this.progreso, required this.color, required this.fondo});

  @override
  void paint(Canvas canvas, Size size) {
    const grosor = 12.0;
    final rect = Rect.fromLTWH(grosor / 2, grosor / 2, size.width - grosor, size.height - grosor);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor
      ..strokeCap = StrokeCap.round
      ..color = fondo;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);
    final arco = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(rect, -math.pi / 2, math.pi * 2 * progreso, false, arco);
  }

  @override
  bool shouldRepaint(_AnilloPainter o) =>
      o.progreso != progreso || o.color != color || o.fondo != fondo;
}

/// Diálogo para editar la meta anual; es dueño de su propio controller.
class _MetaDialog extends StatefulWidget {
  final int inicial;
  const _MetaDialog({required this.inicial});

  @override
  State<_MetaDialog> createState() => _MetaDialogState();
}

class _MetaDialogState extends State<_MetaDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: '${widget.inicial}');

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Meta anual'),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Libros por leer este año'),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(
          onPressed: () {
            final n = int.tryParse(_ctrl.text.trim());
            if (n != null && n > 0 && n <= 999) Navigator.pop(context, n);
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
