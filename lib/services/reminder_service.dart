import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Notificación local diaria ("no pierdas tu racha"). Todo en el
/// dispositivo, sin servidor. Si algo falla (permiso denegado, plataforma
/// sin soporte) la app sigue funcionando: se devuelve false.
class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _init = false;

  Future<void> _ensureInit() async {
    if (_init) return;
    tzdata.initializeTimeZones();
    try {
      // Sin plugin extra: busca una zona IANA con el mismo desfase actual.
      final off = DateTime.now().timeZoneOffset.inMilliseconds;
      final now = DateTime.now().millisecondsSinceEpoch;
      for (final loc in tz.timeZoneDatabase.locations.values) {
        if (loc.timeZone(now).offset == off) {
          tz.setLocalLocation(loc);
          break;
        }
      }
    } catch (_) {}
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );
    await _plugin.initialize(settings);
    _init = true;
  }

  /// Programa (o reprograma) el recordatorio diario. true si quedó activo.
  Future<bool> schedule(int hour, int minute) async {
    try {
      await _ensureInit();
      await _plugin
          .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      await _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, badge: true, sound: true);
      final now = tz.TZDateTime.now(tz.local);
      var when = tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
      if (when.isBefore(now)) when = when.add(const Duration(days: 1));
      await _plugin.zonedSchedule(
        1,
        'Daily English',
        'Tu clase de hoy te espera. ¡No pierdas tu racha!',
        when,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'daily_reminder',
            'Recordatorio diario',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> cancel() async {
    try {
      await _ensureInit();
      await _plugin.cancel(1);
    } catch (_) {}
  }
}
