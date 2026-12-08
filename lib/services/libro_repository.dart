import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/libro.dart';
import 'libro_api_service.dart';

/// Orden disponible para la biblioteca.
enum OrdenLibros { titulo, autor, calificacion, fecha }

/// Fuente de datos de la app (singleton). Descarga los libros de la API
/// REST, los guarda en memoria y hace sobre esa lista la búsqueda, los
/// filtros y las estadísticas. Las escrituras (POST/PUT/DELETE) van a la API
/// y, si salen bien, actualizan la lista local.
///
/// Es un [ChangeNotifier]: las pantallas lo escuchan para refrescarse cuando
/// cambian los datos, el estado de carga o el error.
class LibroRepository extends ChangeNotifier {
  LibroRepository._();
  static final LibroRepository instance = LibroRepository._();

  static const _kSemillaSubida = 'semilla_api_subida';

  final LibroApiService _api = LibroApiService();

  List<Libro> _libros = [];
  bool _cargando = false;
  bool _cargado = false;
  String? _error;
  Future<void>? _cargaEnCurso;

  /// Todos los libros descargados.
  List<Libro> get libros => List.unmodifiable(_libros);

  /// true mientras se descarga la lista.
  bool get cargando => _cargando;

  /// true cuando la lista se descargó al menos una vez.
  bool get cargado => _cargado;

  /// Mensaje del último error al descargar (null si todo fue bien).
  String? get error => _error;

  // ───────────────────────── GET ─────────────────────────
  /// Descarga todos los libros. Si la API está vacía la primera vez,
  /// sube los 12 libros precargados (una sola vez por instalación).
  /// Varias llamadas a la vez comparten la misma petición.
  Future<void> cargar() => _cargaEnCurso ??= _cargar().whenComplete(() => _cargaEnCurso = null);

  Future<void> _cargar() async {
    _cargando = true;
    _error = null;
    notifyListeners();
    try {
      var libros = await _api.obtenerTodos();
      if (libros.isEmpty && !await _semillaYaSubida()) {
        libros = await _subirSemilla();
      }
      _libros = libros;
      _cargado = true;
    } on ApiException catch (e) {
      _error = e.mensaje;
    } catch (e) {
      debugPrint('Error al cargar libros: $e');
      _error = 'No se pudieron cargar los libros.';
    } finally {
      _cargando = false;
      notifyListeners();
    }
  }

  Future<bool> _semillaYaSubida() async {
    try {
      final p = await SharedPreferences.getInstance();
      return p.getBool(_kSemillaSubida) ?? false;
    } catch (_) {
      return false;
    }
  }

  /// POST de los 12 libros de ejemplo, uno tras otro (MockAPI limita
  /// las peticiones simultáneas).
  Future<List<Libro>> _subirSemilla() async {
    final creados = <Libro>[];
    for (final l in semilla()) {
      creados.add(await _api.crear(l));
      // Se marca con el primer libro subido: si falla a la mitad, en el
      // próximo arranque la API ya no está vacía y no se duplica nada.
      if (creados.length == 1) await _marcarSemilla();
    }
    return creados;
  }

  Future<void> _marcarSemilla() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_kSemillaSubida, true);
    } catch (e) {
      debugPrint('No se pudo guardar la marca de semilla: $e');
    }
  }

  /// Un libro de la lista descargada (null si no existe).
  Libro? porId(String? id) {
    if (id == null) return null;
    for (final l in _libros) {
      if (l.id == id) return l;
    }
    return null;
  }

  /// Libros con filtros opcionales (estado, género, búsqueda por
  /// título/autor, solo favoritos) y orden. Se hace en la app.
  List<Libro> filtrar({
    String? estado,
    String? genero,
    String? busqueda,
    bool soloFavoritos = false,
    OrdenLibros orden = OrdenLibros.fecha,
  }) {
    final q = _normalizar(busqueda ?? '');
    final r = _libros.where((l) {
      if (estado != null && l.estado != estado) return false;
      if (genero != null && l.genero != genero) return false;
      if (soloFavoritos && !l.favorito) return false;
      if (q.isNotEmpty &&
          !_normalizar(l.titulo).contains(q) &&
          !_normalizar(l.autor).contains(q)) {
        return false;
      }
      return true;
    }).toList();

    r.sort(switch (orden) {
      OrdenLibros.titulo => (a, b) => texto(a.titulo, b.titulo),
      OrdenLibros.autor => (a, b) => texto(a.autor, b.autor),
      OrdenLibros.calificacion => (a, b) {
          final c = b.calificacion.compareTo(a.calificacion);
          return c != 0 ? c : texto(a.titulo, b.titulo);
        },
      OrdenLibros.fecha => (a, b) => b.fechaRegistro.compareTo(a.fechaRegistro),
    });
    return r;
  }

  /// Libros con recordatorio programado (para el calendario).
  List<Libro> conRecordatorio() =>
      _libros.where((l) => l.fechaRecordatorio != null).toList()
        ..sort((a, b) => a.fechaRecordatorio!.compareTo(b.fechaRecordatorio!));

  /// Géneros distintos existentes (para los chips de filtro).
  List<String> generos() =>
      {for (final l in _libros) l.genero}.toList()..sort((a, b) => texto(a, b));

  static int texto(String a, String b) => _normalizar(a).compareTo(_normalizar(b));

  /// Minúsculas y sin tildes, para buscar y ordenar como lo hace una persona.
  static String _normalizar(String s) {
    const de = 'áàäâéèëêíìïîóòöôúùüûñ';
    const a = 'aaaaeeeeiiiioooouuuun';
    final b = StringBuffer();
    for (final c in s.trim().toLowerCase().split('')) {
      final i = de.indexOf(c);
      b.write(i >= 0 ? a[i] : c);
    }
    return b.toString();
  }

  // ───────────────────────── POST ─────────────────────────
  /// Crea un libro en la API y devuelve el libro con su id.
  Future<Libro> create(Libro libro) async {
    final creado = await _api.crear(libro);
    _libros = [..._libros, creado];
    notifyListeners();
    return creado;
  }

  // ───────────────────────── PUT ─────────────────────────
  /// Actualiza un libro en la API.
  Future<Libro> update(Libro libro) async {
    final actualizado = await _api.actualizar(libro);
    _reemplazar(actualizado);
    return actualizado;
  }

  /// Cambia solo el favorito (PUT con el libro completo).
  Future<Libro> cambiarFavorito(Libro libro, bool valor) =>
      update(libro.copyWith(favorito: valor));

  /// Guarda o borra la fecha del recordatorio.
  Future<Libro> guardarRecordatorio(Libro libro, DateTime? fecha) => update(fecha == null
      ? libro.copyWith(quitarRecordatorio: true)
      : libro.copyWith(fechaRecordatorio: fecha));

  void _reemplazar(Libro libro) {
    _libros = [for (final l in _libros) l.id == libro.id ? libro : l];
    notifyListeners();
  }

  // ───────────────────────── DELETE ─────────────────────────
  /// Elimina un libro en la API.
  Future<void> delete(String id) async {
    try {
      await _api.eliminar(id);
    } on ApiException catch (e) {
      // Si ya no existía en el servidor, igual se quita de la lista.
      if (!e.mensaje.contains('ya no existe')) rethrow;
    }
    _libros = _libros.where((l) => l.id != id).toList();
    notifyListeners();
  }

  // ───────────────────────── ESTADÍSTICAS ─────────────────────────
  int get total => _libros.length;

  /// Cantidad de libros por estado: {'leyendo': 2, ...}.
  Map<String, int> conteoPorEstado() {
    final r = {for (final e in EstadoLibro.todos) e: 0};
    for (final l in _libros) {
      r[l.estado] = (r[l.estado] ?? 0) + 1;
    }
    return r;
  }

  /// Cantidad de libros por género, de mayor a menor.
  Map<String, int> conteoPorGenero() {
    final r = <String, int>{};
    for (final l in _libros) {
      r[l.genero] = (r[l.genero] ?? 0) + 1;
    }
    final orden = r.entries.toList()
      ..sort((a, b) {
        final c = b.value.compareTo(a.value);
        return c != 0 ? c : texto(a.key, b.key);
      });
    return Map.fromEntries(orden);
  }

  // ───────────────────────── SEMILLA ─────────────────────────
  static String _portada(String isbn) =>
      'https://covers.openlibrary.org/b/isbn/$isbn-L.jpg';

  /// Los 12 libros que precargaba la base local.
  static List<Libro> semilla() {
    final ahora = DateTime.now();
    Libro l(int dias, String t, String a, String g, int anio, int pags, int actual,
            int cal, String estado, String isbn, String resena,
            {bool fav = false}) =>
        Libro(
          titulo: t,
          autor: a,
          genero: g,
          anioPublicacion: anio,
          paginasTotal: pags,
          paginaActual: actual,
          calificacion: cal,
          estado: estado,
          resena: resena,
          portadaUrl: _portada(isbn),
          favorito: fav,
          fechaRegistro: ahora.subtract(Duration(days: dias)),
        );

    return [
      l(1, 'Cien años de soledad', 'Gabriel García Márquez', 'Realismo mágico', 1967,
          471, 188, 0, EstadoLibro.leyendo, '9780060883287',
          'La saga de los Buendía en Macondo: una obra maestra del realismo mágico.',
          fav: true),
      l(2, 'Dune', 'Frank Herbert', 'Ciencia ficción', 1965, 688, 0, 0,
          EstadoLibro.quieroLeer, '9780441172719',
          'Épica de poder, ecología y destino en el planeta desértico Arrakis.'),
      l(3, '1984', 'George Orwell', 'Distopía', 1949, 328, 328, 5, EstadoLibro.leido,
          '9780451524935',
          'Una advertencia inquietante y vigente sobre la vigilancia y la verdad.',
          fav: true),
      l(4, 'El Hobbit', 'J. R. R. Tolkien', 'Fantasía', 1937, 310, 310, 5,
          EstadoLibro.leido, '9780547928227',
          'Una aventura cálida y luminosa que da inicio a la Tierra Media.'),
      l(5, 'Sapiens', 'Yuval Noah Harari', 'Historia', 2011, 498, 120, 0,
          EstadoLibro.leyendo, '9780062316110',
          'Un recorrido provocador por la historia de la humanidad.'),
      l(6, 'Hábitos atómicos', 'James Clear', 'Desarrollo personal', 2018, 320, 0, 0,
          EstadoLibro.quieroLeer, '9780735211292',
          'Pequeños cambios, resultados extraordinarios.'),
      l(7, 'Orgullo y prejuicio', 'Jane Austen', 'Romance', 1813, 432, 432, 4,
          EstadoLibro.leido, '9780141439518',
          'Ingenio, sociedad y un romance inolvidable.'),
      l(8, 'El alquimista', 'Paulo Coelho', 'Ficción', 1988, 208, 0, 0,
          EstadoLibro.quieroLeer, '9780062315007',
          'La fábula de un pastor que persigue su leyenda personal.'),
      l(9, 'El principito', 'Antoine de Saint-Exupéry', 'Fábula', 1943, 96, 96, 5,
          EstadoLibro.leido, '9780156012195',
          'Lo esencial es invisible a los ojos.',
          fav: true),
      l(10, 'La ladrona de libros', 'Markus Zusak', 'Novela histórica', 2005, 552, 0,
          0, EstadoLibro.quieroLeer, '9780375842207',
          'La Alemania nazi narrada por la Muerte, a través de los libros.'),
      l(11, 'El código Da Vinci', 'Dan Brown', 'Thriller', 2003, 489, 489, 3,
          EstadoLibro.leido, '9780307474278',
          'Un thriller trepidante de símbolos y secretos.'),
      l(12, 'Matar a un ruiseñor', 'Harper Lee', 'Clásico', 1960, 336, 90, 0,
          EstadoLibro.leyendo, '9780061120084',
          'Justicia e inocencia vistas por los ojos de una niña.'),
    ];
  }
}
