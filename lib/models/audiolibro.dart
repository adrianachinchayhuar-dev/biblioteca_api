/// Capítulo (sección) de un audiolibro de LibriVox.
class Capitulo {
  final int numero;
  final String titulo;
  final String url;
  final Duration duracion;

  const Capitulo(
      {required this.numero, required this.titulo, required this.url, required this.duracion});
}

/// Audiolibro de LibriVox.
class Audiolibro {
  final String id;
  final String titulo;
  final String autor;
  final String idioma; // en inglés, como lo da la API: "Spanish", "English"…
  final Duration duracion;
  final String portadaUrl; // vacío si el listado no la incluye
  final List<Capitulo> capitulos;

  const Audiolibro({
    required this.id,
    required this.titulo,
    required this.autor,
    required this.idioma,
    required this.duracion,
    this.portadaUrl = '',
    this.capitulos = const [],
  });

  static const _idiomas = {
    'Spanish': 'Español',
    'English': 'Inglés',
    'French': 'Francés',
    'German': 'Alemán',
    'Italian': 'Italiano',
    'Portuguese': 'Portugués',
    'Dutch': 'Neerlandés',
    'Russian': 'Ruso',
    'Chinese': 'Chino',
    'Japanese': 'Japonés',
    'Latin': 'Latín',
    'Multilingual': 'Multilingüe',
  };

  bool get enEspanol => idioma == 'Spanish';

  String get idiomaEtiqueta => _idiomas[idioma] ?? idioma;

  /// "8 h 08 min", "41 min".
  String get duracionTexto {
    if (duracion.inSeconds <= 0) return 'Duración desconocida';
    final h = duracion.inHours;
    final m = duracion.inMinutes % 60;
    if (h == 0) return '${duracion.inMinutes < 1 ? 1 : duracion.inMinutes} min';
    return '$h h ${m.toString().padLeft(2, '0')} min';
  }

  factory Audiolibro.fromJson(Map<String, dynamic> m) {
    int entero(Object? v) => int.tryParse('${v ?? ''}') ?? 0;

    final autores = (m['authors'] is List ? m['authors'] as List : const [])
        .whereType<Map>()
        .map((a) => '${a['first_name'] ?? ''} ${a['last_name'] ?? ''}'.trim())
        .where((n) => n.isNotEmpty)
        .join(', ');

    final capitulos = <Capitulo>[];
    for (final s in (m['sections'] is List ? m['sections'] as List : const []).whereType<Map>()) {
      final url = '${s['listen_url'] ?? ''}'.replaceFirst('http://', 'https://');
      if (url.isEmpty) continue;
      final numero = entero(s['section_number']);
      final titulo = _limpiar(s['title']);
      capitulos.add(Capitulo(
        numero: numero,
        titulo: titulo.isEmpty ? 'Capítulo $numero' : titulo,
        url: url,
        duracion: Duration(seconds: entero(s['playtime'])),
      ));
    }

    return Audiolibro(
      id: '${m['id'] ?? ''}',
      titulo: _limpiar(m['title']),
      autor: autores.isEmpty ? 'Autor desconocido' : autores,
      idioma: '${m['language'] ?? ''}',
      duracion: Duration(seconds: entero(m['totaltimesecs'])),
      portadaUrl: '${m['coverart_thumbnail'] ?? m['coverart_jpg'] ?? ''}',
      capitulos: capitulos,
    );
  }

  /// Quita etiquetas HTML y entidades comunes.
  static String _limpiar(Object? v) => '${v ?? ''}'
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#039;', "'")
      .trim();
}
