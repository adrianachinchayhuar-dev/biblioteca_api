import 'package:flutter/material.dart';

import '../models/libro.dart';
import '../services/notification_service.dart';
import '../services/libro_repository.dart';
import 'detalle_screen.dart';
import 'formulario_screen.dart';

/// Estado de navegación compartido entre pestañas.
class Nav {
  static final ValueNotifier<int> tab = ValueNotifier<int>(0);
  static final ValueNotifier<String> busqueda = ValueNotifier<String>('');
}

/// Abre el detalle de un libro con transición suave (Hero en la portada).
Future<void> abrirDetalle(BuildContext context, Libro libro, String heroTag) {
  return Navigator.of(context).push(
    PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 420),
      reverseTransitionDuration: const Duration(milliseconds: 320),
      pageBuilder: (_, _, _) => DetalleScreen(libro: libro, heroTag: heroTag),
      transitionsBuilder: (_, anim, _, child) =>
          FadeTransition(opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut), child: child),
    ),
  );
}

/// Abre el formulario para crear (libro == null) o editar.
Future<bool?> abrirFormulario(BuildContext context, {Libro? libro}) {
  return Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => FormularioScreen(libro: libro)),
  );
}

/// Elige fecha y hora con DatePicker + TimePicker. Devuelve null si se cancela.
Future<DateTime?> elegirFechaHora(BuildContext context, {DateTime? inicial}) async {
  final ahora = DateTime.now();
  final base = (inicial != null && inicial.isAfter(ahora))
      ? inicial
      : ahora.add(const Duration(hours: 1));
  final fecha = await showDatePicker(
    context: context,
    initialDate: base,
    firstDate: DateTime(ahora.year, ahora.month, ahora.day),
    lastDate: DateTime(ahora.year + 3),
    helpText: 'Día para leer',
  );
  if (fecha == null || !context.mounted) return null;
  final hora = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(base),
    helpText: 'Hora de lectura',
  );
  if (hora == null) return null;
  return DateTime(fecha.year, fecha.month, fecha.day, hora.hour, hora.minute);
}

/// Programa (o reprograma) el recordatorio de un libro ya guardado:
/// primero lo guarda en la API (PUT) y luego agenda la notificación local.
/// Devuelve true si la notificación quedó programada; lanza ApiException si
/// la API falla.
Future<bool> programarRecordatorio(Libro libro, DateTime cuando) async {
  if (libro.id == null) return false;
  final guardado = await LibroRepository.instance.guardarRecordatorio(libro, cuando);
  final id = guardado.idNotificacion;
  await NotificationService.instance.cancelar(id);
  return NotificationService.instance
      .programar(id: id, titulo: guardado.titulo, cuando: cuando);
}
