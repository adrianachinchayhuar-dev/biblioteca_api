import 'package:flutter/material.dart';

import '../models/libro.dart';
import '../theme/app_theme.dart';
import 'portada_libro.dart';

/// Estrellas de calificación. Si [onChanged] es null, son de solo lectura.
class Estrellas extends StatelessWidget {
  final int valor;
  final double size;
  final ValueChanged<int>? onChanged;

  const Estrellas({super.key, required this.valor, this.size = 18, this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final activa = i < valor;
        final icono = Icon(
          activa ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: activa
              ? AppColors.dorado
              : Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.25),
        );
        if (onChanged == null) return icono;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          // Tocar la misma estrella otra vez limpia la calificación.
          onTap: () => onChanged!(valor == i + 1 ? 0 : i + 1),
          child: Padding(padding: const EdgeInsets.all(3), child: icono),
        );
      }),
    );
  }
}

/// Barra de progreso redondeada.
class BarraProgreso extends StatelessWidget {
  final double valor;
  final double alto;
  final Color? color;
  final Color? fondo;
  const BarraProgreso(
      {super.key, required this.valor, this.alto = 8, this.color, this.fondo});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(alto),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: valor.clamp(0, 1)),
        duration: const Duration(milliseconds: 700),
        curve: Curves.easeOutCubic,
        builder: (_, v, _) => LinearProgressIndicator(
          value: v,
          minHeight: alto,
          color: color ?? cs.primary,
          backgroundColor: fondo ?? cs.onSurface.withValues(alpha: 0.1),
        ),
      ),
    );
  }
}

/// Tarjeta con esquinas redondeadas y sombra suave.
class TarjetaSuave extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final double radio;

  const TarjetaSuave({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color,
    this.radio = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(radio),
        boxShadow: AppTheme.sombra(context),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(radio),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    );
  }
}

/// Etiqueta pequeña del estado de lectura.
class EstadoBadge extends StatelessWidget {
  final String estado;
  const EstadoBadge({super.key, required this.estado});

  @override
  Widget build(BuildContext context) {
    final (color, icono) = switch (estado) {
      EstadoLibro.leyendo => (AppColors.dorado, Icons.menu_book_rounded),
      EstadoLibro.leido => (AppColors.salvia, Icons.check_circle_rounded),
      _ => (const Color(0xFF9B8F7E), Icons.bookmark_rounded),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icono, size: 14, color: color),
        const SizedBox(width: 5),
        Text(EstadoLibro.etiqueta(estado),
            style: TextStyle(
                fontSize: 11.5, fontWeight: FontWeight.w600, color: color)),
      ]),
    );
  }
}

/// Título de sección con acción opcional.
class TituloSeccion extends StatelessWidget {
  final String texto;
  final String? accion;
  final VoidCallback? onAccion;
  const TituloSeccion(this.texto, {super.key, this.accion, this.onAccion});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(texto, style: Theme.of(context).textTheme.titleLarge),
        if (accion != null)
          TextButton(
            onPressed: onAccion,
            child: Text(accion!,
                style: TextStyle(color: Theme.of(context).colorScheme.secondary)),
          ),
      ],
    );
  }
}

/// Tarjeta de libro para la cuadrícula.
class LibroGridCard extends StatelessWidget {
  final Libro libro;
  final String heroPrefix;
  final VoidCallback onTap;
  const LibroGridCard(
      {super.key, required this.libro, required this.onTap, this.heroPrefix = 'grid'});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(children: [
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: AppTheme.sombra(context),
                  ),
                  child: PortadaLibro(
                    url: libro.portadaUrl,
                    titulo: libro.titulo,
                    autor: libro.autor,
                    radio: 20,
                    heroTag: '${heroPrefix}_${libro.id}',
                  ),
                ),
              ),
              if (libro.favorito)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                        color: cs.surface.withValues(alpha: 0.9), shape: BoxShape.circle),
                    child: const Icon(Icons.favorite_rounded,
                        size: 15, color: Color(0xFFC0615A)),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 10),
          Text(libro.titulo,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontSize: 15)),
          const SizedBox(height: 2),
          Text(libro.autor,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                  fontSize: 12.5, color: cs.onSurface.withValues(alpha: 0.6))),
        ],
      ),
    );
  }
}

/// Fila de libro para la vista de lista.
class LibroListTile extends StatelessWidget {
  final Libro libro;
  final String heroPrefix;
  final VoidCallback onTap;
  const LibroListTile(
      {super.key, required this.libro, required this.onTap, this.heroPrefix = 'list'});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return TarjetaSuave(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        SizedBox(
          width: 64,
          height: 92,
          child: PortadaLibro(
            url: libro.portadaUrl,
            titulo: libro.titulo,
            autor: libro.autor,
            radio: 14,
            heroTag: '${heroPrefix}_${libro.id}',
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(libro.titulo,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(libro.autor,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 13, color: cs.onSurface.withValues(alpha: 0.6))),
            const SizedBox(height: 8),
            Row(children: [
              EstadoBadge(estado: libro.estado),
              const Spacer(),
              if (libro.calificacion > 0) Estrellas(valor: libro.calificacion, size: 14),
            ]),
          ]),
        ),
        if (libro.favorito)
          const Padding(
            padding: EdgeInsets.only(left: 8),
            child: Icon(Icons.favorite_rounded, size: 18, color: Color(0xFFC0615A)),
          ),
      ]),
    );
  }
}

/// Estado vacío elegante.
class EstadoVacio extends StatelessWidget {
  final IconData icono;
  final String titulo;
  final String mensaje;
  final Widget? accion;
  const EstadoVacio(
      {super.key,
      required this.icono,
      required this.titulo,
      required this.mensaje,
      this.accion});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(26),
            decoration: BoxDecoration(
                color: cs.secondary.withValues(alpha: 0.15), shape: BoxShape.circle),
            child: Icon(icono, size: 46, color: cs.secondary),
          ),
          const SizedBox(height: 22),
          Text(titulo,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(mensaje,
              textAlign: TextAlign.center,
              style: TextStyle(color: cs.onSurface.withValues(alpha: 0.6), height: 1.4)),
          if (accion != null) ...[const SizedBox(height: 22), accion!],
        ]),
      ),
    );
  }
}

/// Navegación inferior flotante y redondeada.
class BarraNavegacionFlotante extends StatelessWidget {
  final int indice;
  final ValueChanged<int> onCambio;
  const BarraNavegacionFlotante(
      {super.key, required this.indice, required this.onCambio});

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Inicio'),
    (Icons.auto_stories_outlined, Icons.auto_stories_rounded, 'Biblioteca'),
    (Icons.shelves, Icons.shelves, 'Mi estante'),
    (Icons.headphones_outlined, Icons.headphones_rounded, 'Escuchar'),
    (Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Calendario'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Perfil'),
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final oscuro = Theme.of(context).brightness == Brightness.dark;
    final fondoBarra = oscuro ? AppColors.tarjetaOscura : AppColors.oliva;
    final activoBg = oscuro ? AppColors.dorado : AppColors.crema;
    final activoFg = oscuro ? AppColors.fondoOscuro : AppColors.oliva;

    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: fondoBarra,
          borderRadius: BorderRadius.circular(34),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 28,
                offset: const Offset(0, 12)),
          ],
        ),
        child: Row(
          children: List.generate(_items.length, (i) {
            final activo = i == indice;
            final it = _items[i];
            // La pestaña activa recibe más ancho (flex) y su contenido se
            // reduce con FittedBox si no cabe (pantallas angostas / texto grande).
            return Expanded(
              flex: activo ? 25 : 10,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onCambio(i),
                child: Center(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 280),
                    curve: Curves.easeOutCubic,
                    height: 46,
                    padding: EdgeInsets.symmetric(horizontal: activo ? 10 : 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: activo ? activoBg : Colors.transparent,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(activo ? it.$2 : it.$1,
                            size: 23,
                            color: activo
                                ? activoFg
                                : (oscuro
                                    ? cs.onSurface.withValues(alpha: 0.55)
                                    : Colors.white70)),
                        if (activo)
                          Padding(
                            padding: const EdgeInsets.only(left: 6),
                            child: Text(it.$3,
                                maxLines: 1,
                                softWrap: false,
                                style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: activoFg)),
                          ),
                      ]),
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// Muestra un mensaje breve abajo (verde si es éxito, rojo si es error).
void mostrarMensaje(BuildContext context, String texto, {bool error = false}) {
  mostrarMensajeEn(ScaffoldMessenger.of(context), texto, error: error);
}

/// Igual que [mostrarMensaje], con un messenger capturado antes de un await.
void mostrarMensajeEn(ScaffoldMessengerState messenger, String texto,
    {bool error = false}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Row(children: [
        Icon(error ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded,
            color: Colors.white, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(texto)),
      ]),
      backgroundColor: error ? const Color(0xFFB5524B) : const Color(0xFF5E7A5A),
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 100),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ));
}

/// Pantalla de error de conexión con botón para reintentar.
class ErrorConexion extends StatelessWidget {
  final String titulo;
  final String mensaje;
  final VoidCallback onReintentar;
  const ErrorConexion(
      {super.key,
      required this.mensaje,
      required this.onReintentar,
      this.titulo = 'Sin conexión con la biblioteca'});

  @override
  Widget build(BuildContext context) {
    return EstadoVacio(
      icono: Icons.cloud_off_rounded,
      titulo: titulo,
      mensaje: mensaje,
      accion: FilledButton.icon(
        onPressed: onReintentar,
        icon: const Icon(Icons.refresh_rounded),
        label: const Text('Reintentar'),
      ),
    );
  }
}
