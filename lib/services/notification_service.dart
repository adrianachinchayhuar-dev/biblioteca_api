import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Notificaciones locales programadas ("Hora de leer 📖").
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _listo = false;

  static const _canalId = 'recordatorios_lectura';

  Future<void> init() async {
    if (_listo) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('America/Lima'));

      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(settings: const InitializationSettings(android: android));
      _listo = true;
    } catch (e) {
      debugPrint('Error al iniciar notificaciones: $e');
    }
  }

  /// Pide permisos en tiempo de ejecución (Android 13+ y alarmas exactas).
  Future<bool> pedirPermisos() async {
    try {
      final android = _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      final notif = await android?.requestNotificationsPermission() ?? true;
      await android?.requestExactAlarmsPermission();
      return notif;
    } catch (e) {
      debugPrint('Error al pedir permisos: $e');
      return false;
    }
  }

  /// Programa la notificación del libro [id] para la fecha [cuando].
  Future<bool> programar({
    required int id,
    required String titulo,
    required DateTime cuando,
  }) async {
    try {
      await init();
      await pedirPermisos();
      final fecha = tz.TZDateTime.from(cuando, tz.local);
      if (fecha.isBefore(tz.TZDateTime.now(tz.local))) return false;

      const detalles = NotificationDetails(
        android: AndroidNotificationDetails(
          _canalId,
          'Recordatorios de lectura',
          channelDescription: 'Avisos para leer tus libros',
          importance: Importance.high,
          priority: Priority.high,
        ),
      );

      Future<void> agendar(AndroidScheduleMode modo) => _plugin.zonedSchedule(
            id: id,
            title: 'Hora de leer 📖',
            body: titulo,
            scheduledDate: fecha,
            notificationDetails: detalles,
            androidScheduleMode: modo,
          );

      try {
        await agendar(AndroidScheduleMode.exactAllowWhileIdle);
      } catch (_) {
        // Si no hay permiso de alarma exacta, se usa una alarma inexacta.
        await agendar(AndroidScheduleMode.inexactAllowWhileIdle);
      }
      return true;
    } catch (e) {
      debugPrint('Error al programar notificación: $e');
      return false;
    }
  }

  /// Cancela la notificación del libro [id].
  Future<void> cancelar(int id) async {
    try {
      await _plugin.cancel(id: id);
    } catch (e) {
      debugPrint('Error al cancelar notificación: $e');
    }
  }
}
