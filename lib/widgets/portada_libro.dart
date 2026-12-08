import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shimmer/shimmer.dart';

import '../theme/app_theme.dart';

/// Portada de un libro: descarga la imagen con caché, muestra un shimmer
/// mientras carga y una portada genérica bonita si falla o no existe.
class PortadaLibro extends StatelessWidget {
  final String url;
  final String titulo;
  final String autor;
  final double radio;
  final String? heroTag;
  final BoxFit fit;

  const PortadaLibro({
    super.key,
    required this.url,
    required this.titulo,
    required this.autor,
    this.radio = 18,
    this.heroTag,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    final oscuro = Theme.of(context).brightness == Brightness.dark;

    Widget imagen;
    if (url.trim().isEmpty) {
      imagen = _Respaldo(titulo: titulo, autor: autor);
    } else {
      imagen = CachedNetworkImage(
        imageUrl: url.trim(),
        fit: fit,
        fadeInDuration: const Duration(milliseconds: 250),
        placeholder: (_, _) => Shimmer.fromColors(
          baseColor: oscuro ? const Color(0xFF38332E) : const Color(0xFFE6DFD2),
          highlightColor: oscuro ? const Color(0xFF4A443D) : const Color(0xFFF7F3EA),
          child: Container(color: Colors.white),
        ),
        errorWidget: (_, _, _) => _Respaldo(titulo: titulo, autor: autor),
      );
    }

    final recortada = ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: SizedBox.expand(child: imagen),
    );

    if (heroTag == null) return recortada;
    return Hero(tag: heroTag!, child: recortada);
  }
}

/// Portada genérica con título y autor.
class _Respaldo extends StatelessWidget {
  final String titulo;
  final String autor;
  const _Respaldo({required this.titulo, required this.autor});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.salvia, AppColors.oliva],
        ),
      ),
      child: LayoutBuilder(builder: (context, c) {
        final ancho = c.maxWidth;
        return Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.auto_stories_rounded,
                color: AppColors.dorado, size: (ancho * 0.16).clamp(14, 28)),
            Flexible(
              child: Text(
                titulo.isEmpty ? 'Sin título' : titulo,
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.playfairDisplay(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: (ancho * 0.13).clamp(11, 22),
                  height: 1.15,
                ),
              ),
            ),
            Text(
              autor,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                color: Colors.white70,
                fontSize: (ancho * 0.075).clamp(9, 13),
              ),
            ),
          ],
        );
      }),
    );
  }
}
