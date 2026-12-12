import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static const _channelId = 'mediTrack_rappels';
  static const _channelName = 'Rappels MediTrack';
  static const _channelDescription = 'Rappel horaire de prise';

  static bool _initialized = false;

  static Future<void> init({bool force = false}) async {
    if (_initialized && !force) return;

    tz_data.initializeTimeZones();
    await _setLocalTimeZone();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(initSettings);

    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  static Future<void> _setLocalTimeZone() async {
    try {
      final dynamic info = await FlutterTimezone.getLocalTimezone();
      final String name = info is String ? info : info.identifier as String;
      tz.setLocalLocation(tz.getLocation(name));
    } catch (e) {
      debugPrint('Impossible de détecter le fuseau horaire: $e');
    }
  }

  static Future<void> showTestNotification() async {
    await init();

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.high,
    );
    const notificationDetails = NotificationDetails(android: androidDetails);

    await _notifications.show(
      9999,
      'MediTrack',
      'Notification de test : tout fonctionne !',
      notificationDetails,
    );
  }

  static Future<void> scheduleReminder({
    required int id_t,
    required String nom,
    required String dosage,
    required String nom_trait,
    required DateTime heur_prise,
  }) async {
    await init();

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.high,
    );
    const notificationDetails = NotificationDetails(android: androidDetails);

    var targetTime = heur_prise;
    if (targetTime.isBefore(DateTime.now())) {
      targetTime = targetTime.add(const Duration(days: 1));
    }

    final tzScheduledTime = tz.TZDateTime.from(targetTime, tz.local);

    Future<void> schedule(AndroidScheduleMode mode) {
      return _notifications.zonedSchedule(
        id_t,
        'Heure du médicament - $nom_trait',
        "$nom - $dosage : c'est l'heure de la prise !",
        tzScheduledTime,
        notificationDetails,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    }

    try {
      await schedule(AndroidScheduleMode.exactAllowWhileIdle);
    } on PlatformException catch (e) {
      if (e.code == 'exact_alarms_not_permitted') {
        await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
      } else {
        rethrow;
      }
    }
  }

  static Future<void> cancelRappel(int idT) async {
    await _notifications.cancel(idT);
  }

  static Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }
}