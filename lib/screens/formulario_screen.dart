import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../services/libro_repository.dart';
import '../models/libro.dart';
import '../services/notification_service.dart';
import '../widgets/componentes.dart';
import '../widgets/portada_libro.dart';
import 'navegacion.dart';

/// Formulario para crear o editar un libro.
class FormularioScreen extends StatefulWidget {
  final Libro? libro; // null = crear
  const FormularioScreen({super.key, this.libro});

  @override
  State<FormularioScreen> createState() => _FormularioScreenState();
}

class _FormularioScreenState extends State<FormularioScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titulo;
  late final TextEditingController _autor;
  late final TextEditingController _genero;
  late final TextEditingController _anio;
  late final TextEditingController _total;
  late final TextEditingController _actual;
  late final TextEditingController _resena;
  late final TextEditingController _isbn;
  late final TextEditingController _url;

  late String _estado;
  late int _calificacion;
  DateTime? _recordatorio;
  bool _guardando = false; // evita guardar duplicado con doble toque

  static const _generosSugeridos = [
    'Ficción', 'Fantasía', 'Ciencia ficción', 'Romance', 'Thriller',
    'Historia', 'Desarrollo personal', 'Clásico', 'Biografía', 'Poesía',
  ];

  bool get _editando => widget.libro != null;

  @override
  void initState() {
    super.initState();
    final l = widget.libro;
    _titulo = TextEditingController(text: l?.titulo ?? '');
    _autor = TextEditingController(text: l?.autor ?? '');
    _genero = TextEditingController(text: l?.genero ?? '');
    _anio = TextEditingController(
        text: (l != null && l.anioPublicacion > 0) ? '${l.anioPublicacion}' : '');
    _total = TextEditingController(
        text: (l != null && l.paginasTotal > 0) ? '${l.paginasTotal}' : '');
    _actual = TextEditingController(text: l != null ? '${l.paginaActual}' : '0');
    _resena = TextEditingController(text: l?.resena ?? '');
    _isbn = TextEditingController();
    _url = TextEditingController(text: l?.portadaUrl ?? '');
    _estado = l?.estado ?? EstadoLibro.quieroLeer;
    _calificacion = l?.calificacion ?? 0;
    _recordatorio = l?.fechaRecordatorio;
  }

  @override
  void dispose() {
    // Solo se liberan los controladores; la BD (singleton) NO se cierra aquí.
    for (final c in [_titulo, _autor, _genero, _anio, _total, _actual, _resena, _isbn, _url]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Arma la URL de portada de Open Library cuando el ISBN es válido (10 o 13).
  void _onIsbn(String v) {
    final limpio = v.replaceAll(RegExp(r'[\s-]'), '');
    if (limpio.length == 10 || limpio.length == 13) {
      setState(() => _url.text =
          'https://covers.openlibrary.org/b/isbn/$limpio-L.jpg?default=false');
    }
  }

  String? _requerido(String? v, String campo) =>
      (v == null || v.trim().isEmpty) ? '$campo es obligatorio' : null;

  String? _numeroOpcional(String? v) {
    if (v == null || v.trim().isEmpty) return null;
    final n = int.tryParse(v.trim());
    if (n == null || n < 0) return 'Ingresa un número válido';
    return null;
  }

  Future<void> _elegirRecordatorio() async {
    final f = await elegirFechaHora(context, inicial: _recordatorio);
    if (!mounted) return;
    if (f != null) setState(() => _recordatorio = f);
  }

  Future<void> _guardar() async {
    if (_guardando) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _guardando = true);

    final total = int.tryParse(_total.text.trim()) ?? 0;
    var actual = int.tryParse(_actual.text.trim()) ?? 0;
    if (_estado == EstadoLibro.leido && total > 0) actual = total;
    if (_estado == EstadoLibro.quieroLeer) actual = 0;

    final base = widget.libro;
    final libro = Libro(
      id: base?.id,
      titulo: _titulo.text.trim(),
      autor: _autor.text.trim(),
      genero: _genero.text.trim().isEmpty ? 'General' : _genero.text.trim(),
      anioPublicacion: int.tryParse(_anio.text.trim()) ?? 0,
      paginasTotal: total,
      paginaActual: actual,
      calificacion: _calificacion,
      estado: _estado,
      resena: _resena.text.trim(),
      portadaUrl: _url.text.trim(),
      favorito: base?.favorito ?? false,
      fechaRegistro: base?.fechaRegistro ?? DateTime.now(),
      fechaRecordatorio: _recordatorio,
    );

    // Se captura antes de los await para no usar el context después.
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);

    try {
      final repo = LibroRepository.instance;
      final Libro guardado;
      if (_editando) {
        guardado = await repo.update(libro); // PUT
        await NotificationService.instance
            .cancelar(guardado.idNotificacion); // se reprograma abajo
      } else {
        guardado = await repo.create(libro); // POST
      }

      var aviso = _editando ? 'Cambios guardados' : '"${guardado.titulo}" se agregó a tu biblioteca';
      if (_recordatorio != null) {
        final ok = await NotificationService.instance.programar(
            id: guardado.idNotificacion, titulo: guardado.titulo, cuando: _recordatorio!);
        if (!ok) aviso = '$aviso. El recordatorio debe ser a una hora futura.';
      }
      mostrarMensajeEn(messenger, aviso);
      if (!mounted) return;
      navigator.pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      mostrarMensajeEn(messenger, 'No se pudo guardar: $e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final suave = cs.onSurface.withValues(alpha: 0.6);
    final tt = Theme.of(context).textTheme;
    final fechaFmt = DateFormat("d 'de' MMMM, HH:mm", 'es');

    Widget etiqueta(String t) => Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 18),
          child: Text(t, style: tt.titleMedium),
        );

    return Scaffold(
      appBar: AppBar(title: Text(_editando ? 'Editar libro' : 'Nuevo libro')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          children: [
            // Vista previa de portada en vivo
            Center(
              child: Container(
                width: 130,
                height: 190,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black.withValues(alpha: 0.18),
                        blurRadius: 26,
                        offset: const Offset(0, 12)),
                  ],
                ),
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _url,
                  builder: (_, v, _) => ListenableBuilder(
                    listenable: Listenable.merge([_titulo, _autor]),
                    builder: (_, _) => PortadaLibro(
                      key: ValueKey(v.text),
                      url: v.text,
                      titulo: _titulo.text,
                      autor: _autor.text,
                      radio: 22,
                    ),
                  ),
                ),
              ),
            ),
            etiqueta('Datos principales'),
            TextFormField(
              controller: _titulo,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Título *'),
              validator: (v) => _requerido(v, 'El título'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _autor,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Autor *'),
              validator: (v) => _requerido(v, 'El autor'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _genero,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(labelText: 'Género'),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                for (final g in _generosSugeridos)
                  ActionChip(
                    label: Text(g),
                    onPressed: () => setState(() => _genero.text = g),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: TextFormField(
                  controller: _anio,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Año'),
                  validator: (v) {
                    final e = _numeroOpcional(v);
                    if (e != null) return e;
                    final n = int.tryParse((v ?? '').trim());
                    if (n != null && n > DateTime.now().year) return 'Año no válido';
                    return null;
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _total,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Págs. totales'),
                  validator: _numeroOpcional,
                ),
              ),
            ]),
            etiqueta('Lectura'),
            Wrap(
              spacing: 8,
              children: [
                for (final e in EstadoLibro.todos)
                  ChoiceChip(
                    label: Text(EstadoLibro.etiqueta(e)),
                    selected: _estado == e,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _estado = e),
                  ),
              ],
            ),
            if (_estado == EstadoLibro.leyendo) ...[
              const SizedBox(height: 14),
              TextFormField(
                controller: _actual,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Página actual'),
                validator: (v) {
                  final e = _numeroOpcional(v);
                  if (e != null) return e;
                  final a = int.tryParse((v ?? '').trim()) ?? 0;
                  final t = int.tryParse(_total.text.trim()) ?? 0;
                  if (t > 0 && a > t) return 'No puede superar las páginas totales ($t)';
                  return null;
                },
              ),
            ],
            etiqueta('Calificación'),
            Estrellas(
                valor: _calificacion,
                size: 34,
                onChanged: (v) => setState(() => _calificacion = v)),
            etiqueta('Portada'),
            TextFormField(
              controller: _isbn,
              keyboardType: TextInputType.number,
              onChanged: _onIsbn,
              decoration: const InputDecoration(
                labelText: 'ISBN (opcional)',
                helperText: 'Arma la portada automáticamente desde Open Library',
                prefixIcon: Icon(Icons.qr_code_2_rounded),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _url,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                labelText: 'URL de la portada',
                prefixIcon: const Icon(Icons.link_rounded),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.content_paste_rounded),
                  tooltip: 'Pegar',
                  onPressed: () async {
                    final d = await Clipboard.getData(Clipboard.kTextPlain);
                    if (d?.text != null) setState(() => _url.text = d!.text!.trim());
                  },
                ),
              ),
            ),
            etiqueta('Reseña'),
            TextFormField(
              controller: _resena,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: '¿Qué te pareció?'),
            ),
            etiqueta('Recordatorio de lectura'),
            TarjetaSuave(
              onTap: _elegirRecordatorio,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              child: Row(children: [
                Icon(Icons.alarm_rounded, color: cs.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _recordatorio == null
                        ? 'Programar fecha y hora'
                        : fechaFmt.format(_recordatorio!),
                    style: TextStyle(color: _recordatorio == null ? suave : null),
                  ),
                ),
                if (_recordatorio != null)
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => setState(() => _recordatorio = null),
                  )
                else
                  Icon(Icons.chevron_right_rounded, color: suave),
              ]),
            ),
            const SizedBox(height: 28),
            FilledButton.icon(
              onPressed: _guardando ? null : _guardar,
              icon: _guardando
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.check_rounded),
              label: Text(_editando ? 'Guardar cambios' : 'Agregar a mi biblioteca'),
            ),
          ],
        ),
      ),
    );
  }
}
