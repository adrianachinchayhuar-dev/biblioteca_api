/// Estados posibles de lectura de un libro.
class EstadoLibro {
  static const quieroLeer = 'quiero_leer';
  static const leyendo = 'leyendo';
  static const leido = 'leido';

  static const todos = [quieroLeer, leyendo, leido];

  static String etiqueta(String e) {
    switch (e) {
      case leyendo:
        return 'Leyendo';
      case leido:
        return 'Leído';
      default:
        return 'Quiero leer';
    }
  }
}

/// Modelo del recurso `libros` de MockAPI.
class Libro {
  final String? id; // lo genera MockAPI

  final String titulo;
  final String autor;
  final String genero;
  final int anioPublicacion;
  final int paginasTotal;
  final int paginaActual;
  final int calificacion; // 0 - 5
  final String estado;
  final String resena;
  final String portadaUrl;
  final bool favorito;
  final DateTime fechaRegistro;
  final DateTime? fechaRecordatorio;

  const Libro({
    this.id,
    required this.titulo,
    required this.autor,
    this.genero = 'General',
    this.anioPublicacion = 0,
    this.paginasTotal = 0,
    this.paginaActual = 0,
    this.calificacion = 0,
    this.estado = EstadoLibro.quieroLeer,
    this.resena = '',
    this.portadaUrl = '',
    this.favorito = false,
    required this.fechaRegistro,
    this.fechaRecordatorio,
  });

  /// Progreso de lectura entre 0.0 y 1.0.
  double get progreso {
    if (paginasTotal <= 0) return estado == EstadoLibro.leido ? 1 : 0;
    return (paginaActual / paginasTotal).clamp(0.0, 1.0);
  }

  Libro copyWith({
    String? id,
    String? titulo,
    String? autor,
    String? genero,
    int? anioPublicacion,
    int? paginasTotal,
    int? paginaActual,
    int? calificacion,
    String? estado,
    String? resena,
    String? portadaUrl,
    bool? favorito,
    DateTime? fechaRegistro,
    DateTime? fechaRecordatorio,
    bool quitarRecordatorio = false,
  }) {
    return Libro(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      autor: autor ?? this.autor,
      genero: genero ?? this.genero,
      anioPublicacion: anioPublicacion ?? this.anioPublicacion,
      paginasTotal: paginasTotal ?? this.paginasTotal,
      paginaActual: paginaActual ?? this.paginaActual,
      calificacion: calificacion ?? this.calificacion,
      estado: estado ?? this.estado,
      resena: resena ?? this.resena,
      portadaUrl: portadaUrl ?? this.portadaUrl,
      favorito: favorito ?? this.favorito,
      fechaRegistro: fechaRegistro ?? this.fechaRegistro,
      fechaRecordatorio:
          quitarRecordatorio ? null : (fechaRecordatorio ?? this.fechaRecordatorio),
    );
  }

  /// Id numérico estable para las notificaciones locales (que usan int).
  int get idNotificacion {
    final n = int.tryParse(id ?? '');
    if (n != null) return n & 0x7fffffff;
    var h = 0x811c9dc5; // FNV-1a de 32 bits
    for (final c in (id ?? titulo).codeUnits) {
      h = ((h ^ c) * 0x01000193) & 0xffffffff;
    }
    return h & 0x7fffffff;
  }

  /// JSON que se envía a la API (POST/PUT). El id va en la URL, no en el cuerpo.
  Map<String, dynamic> toJson() => {
        'titulo': titulo,
        'autor': autor,
        'genero': genero,
        'anioPublicacion': anioPublicacion,
        'paginasTotal': paginasTotal,
        'paginaActual': paginaActual,
        'calificacion': calificacion,
        'estado': estado,
        'resena': resena,
        'portadaUrl': portadaUrl,
        'favorito': favorito,
        'fechaRegistro': fechaRegistro.toIso8601String(),
        'fechaRecordatorio': fechaRecordatorio?.toIso8601String(),
      };

  /// Construye un Libro desde el JSON de la API. Tolera tipos distintos
  /// (p. ej. números como texto) por si el esquema de MockAPI cambia.
  factory Libro.fromJson(Map<String, dynamic> m) => Libro(
        id: m['id']?.toString(),
        titulo: _texto(m['titulo']),
        autor: _texto(m['autor']),
        genero: _texto(m['genero'], 'General'),
        anioPublicacion: _entero(m['anioPublicacion']),
        paginasTotal: _entero(m['paginasTotal']),
        paginaActual: _entero(m['paginaActual']),
        calificacion: _entero(m['calificacion']).clamp(0, 5),
        estado: EstadoLibro.todos.contains(m['estado'])
            ? m['estado'] as String
            : EstadoLibro.quieroLeer,
        resena: _texto(m['resena']),
        portadaUrl: _texto(m['portadaUrl']),
        favorito: _booleano(m['favorito']),
        fechaRegistro: _fecha(m['fechaRegistro']) ?? DateTime.now(),
        fechaRecordatorio: _fecha(m['fechaRecordatorio']),
      );

  static String _texto(Object? v, [String porDefecto = '']) {
    final t = v?.toString() ?? '';
    return t.isEmpty ? porDefecto : t;
  }

  static int _entero(Object? v) => switch (v) {
        int n => n,
        num n => n.round(),
        String s => int.tryParse(s) ?? double.tryParse(s)?.round() ?? 0,
        _ => 0,
      };

  static bool _booleano(Object? v) => switch (v) {
        bool b => b,
        num n => n != 0,
        String s => s.toLowerCase() == 'true' || s == '1',
        _ => false,
      };

  static DateTime? _fecha(Object? v) {
    if (v == null) return null;
    final t = v.toString().trim();
    return t.isEmpty ? null : DateTime.tryParse(t)?.toLocal();
  }
}
