import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:palette_generator/palette_generator.dart';

/// Saca el color principal de una portada (para pintar el lomo del libro)
/// y lo recuerda mientras la app esté abierta.
class ColorPortadaService {
  ColorPortadaService._();
  static final ColorPortadaService instance = ColorPortadaService._();

  final Map<String, Color> _colores = {};
  final Map<String, Future<Color?>> _enCurso = {};

  /// Color ya calculado (null si todavía no se conoce).
  Color? enCache(String url) => _colores[url];

  /// Calcula el color de la portada. Devuelve null si no hay imagen o falla.
  Future<Color?> obtener(String url) {
    if (url.trim().isEmpty) return Future.value();
    final c = _colores[url];
    if (c != null) return Future.value(c);
    return _enCurso[url] ??= _calcular(url).whenComplete(() => _enCurso.remove(url));
  }

  /// Open Library a veces corta la conexión: se intenta dos veces.
  Future<Color?> _calcular(String url) async =>
      await _intentar(url) ??
      await Future.delayed(const Duration(seconds: 3), () => _intentar(url));

  Future<Color?> _intentar(String url) async {
    try {
      final paleta = await PaletteGenerator.fromImageProvider(
        CachedNetworkImageProvider(url.trim()),
        size: const Size(80, 120),
        maximumColorCount: 10,
      );
      final color = paleta.dominantColor?.color ?? paleta.vibrantColor?.color;
      if (color != null) _colores[url] = color;
      return color;
    } catch (e) {
      debugPrint('No se pudo leer el color de la portada: $e');
      return null;
    }
  }
}
