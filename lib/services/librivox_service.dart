import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/audiolibro.dart';
import 'libro_api_service.dart' show ApiException;

/// Un tramo de resultados y desde dónde pedir el siguiente.
typedef PaginaAudiolibros = ({List<Audiolibro> libros, int siguiente, bool hayMas});

/// Cliente de la API pública de LibriVox.
///
/// Particularidades de la API que se resuelven aquí:
///  * `title=^texto` busca por el comienzo del título, y los títulos se
///    guardan sin el artículo inicial ("El cocodrilo" → "cocodrilo").
///  * No filtra por idioma: para ver solo español hay que revisar el
///    catálogo por tramos y quedarse con los que son en español.
///  * Responde 404 cuando no hay resultados.
class LibrivoxService {
  LibrivoxService({http.Client? cliente}) : _cliente = cliente ?? http.Client();

  static final LibrivoxService instance = LibrivoxService();

  static const _base = 'https://librivox.org/api/feed/audiobooks';

  /// LibriVox es lento a ratos.
  static const _timeout = Duration(seconds: 60);

  static const _porPagina = 20;
  static const _porTramoEspanol = 200;
  static const _camposLista = '{id,title,authors,language,totaltimesecs}';

  final http.Client _cliente;
  final Map<String, Future<String>> _portadas = {};

  /// Quita el artículo inicial, igual que hacen los títulos de LibriVox.
  static String sinArticulo(String texto) => texto
      .trim()
      .replaceFirst(
          RegExp(r'^(el|la|los|las|un|una|the|a|an)\s+', caseSensitive: false), '');

  /// Un tramo de audiolibros, opcionalmente filtrado por título y/o español.
  Future<PaginaAudiolibros> buscar(
      {String texto = '', bool soloEspanol = false, int offset = 0}) async {
    final titulo = sinArticulo(texto);
    // Al revisar el catálogo en español se piden tramos grandes y sin
    // portadas (con ellas la API tarda más de un minuto).
    final tramo = soloEspanol ? _porTramoEspanol : _porPagina;
    final todos = await _pedir({
      'limit': '$tramo',
      'offset': '$offset',
      if (titulo.isNotEmpty) 'title': '^$titulo',
      if (soloEspanol) 'fields': _camposLista,
      if (!soloEspanol) ...{
        'extended': '1',
        'coverart': '1',
        'fields': '{id,title,authors,language,totaltimesecs,coverart_thumbnail}',
      },
    });
    return (
      libros: soloEspanol ? todos.where((a) => a.enEspanol).toList() : todos,
      siguiente: offset + tramo,
      hayMas: todos.length == tramo,
    );
  }

  /// Un audiolibro con portada y capítulos.
  Future<Audiolibro> detalle(String id) async {
    final r = await _pedir({'id': id, 'extended': '1', 'coverart': '1'});
    if (r.isEmpty) throw const ApiException('No se encontró el audiolibro.');
    return r.first;
  }

  /// Portada de un audiolibro del listado en español ('' si no tiene).
  Future<String> portada(String id) => _portadas[id] ??= _pedir({
        'id': id,
        'extended': '1',
        'coverart': '1',
        'fields': '{id,coverart_thumbnail}',
      }).then((r) => r.isEmpty ? '' : r.first.portadaUrl).catchError((Object _) {
        _portadas.remove(id); // se reintentará la próxima vez
        return '';
      });

  Future<List<Audiolibro>> _pedir(Map<String, String> parametros) async {
    final uri = Uri.parse(_base).replace(queryParameters: {'format': 'json', ...parametros});
    final http.Response r;
    try {
      r = await _cliente.get(uri).timeout(_timeout);
    } on SocketException {
      throw const ApiException('Sin conexión a internet. Revisa tu red e inténtalo de nuevo.');
    } on TimeoutException {
      throw const ApiException('LibriVox tardó demasiado en responder.');
    } on http.ClientException {
      throw const ApiException('No se pudo conectar con LibriVox.');
    }
    if (r.statusCode == 404) return const []; // sin resultados
    if (r.statusCode != 200) {
      throw ApiException('LibriVox tuvo un problema (${r.statusCode}).');
    }
    try {
      final datos = jsonDecode(utf8.decode(r.bodyBytes));
      final libros = (datos as Map)['books'];
      // La API a veces devuelve un mapa en lugar de una lista.
      final lista = libros is Map ? libros.values : (libros as List? ?? const []);
      return lista
          .whereType<Map>()
          .map((m) => Audiolibro.fromJson(Map<String, dynamic>.from(m)))
          .toList();
    } catch (_) {
      throw const ApiException('LibriVox devolvió datos no válidos.');
    }
  }
}
