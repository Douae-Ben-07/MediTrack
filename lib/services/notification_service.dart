import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:meditrack/data/database_helper.dart';
import 'package:meditrack/services/missed_dose_alarm.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

const String kActionPris = 'PRIS';
const String kActionArreter = 'ARRETER';

@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) async {
  DartPluginRegistrant.ensureInitialized();
  await NotificationService.traiterReponse(response);
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  static const _channelId = 'mediTrack_rappels_v2';
  static const _channelName = 'Rappels MediTrack';
  static const _channelDescription = "Rappel avant l'heure de prise";

  static const _alarmChannelId = 'mediTrack_alarme_v4';
  static const _alarmChannelName = 'Alarme médicament';
  static const _alarmChannelDescription =
      "Alarme sonore à l'heure de prise du médicament";

  // Remplace par RawResourceAndroidNotificationSound('alarm_loop') uniquement
  // si android/app/src/main/res/raw/alarm_loop.wav existe et est valide.
  static const _alarmSound = RawResourceAndroidNotificationSound('alarm_loop');

  static const int minutesAvant = 10;
  static const int _dureeAlarmeMs = 120000;
  static const int _rappelOffset = 100000;

  static bool _initialized = false;

  static Future<void> init({bool force = false}) async {
    if (_initialized && !force) return;

    tz_data.initializeTimeZones();
    await _setLocalTimeZone();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: traiterReponse,
      onDidReceiveBackgroundNotificationResponse: notificationTapBackground,
    );

    final android = _notifications.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    final notifGranted = await android?.requestNotificationsPermission();
    debugPrint('[MediTrack] Permission notifications: $notifGranted');

    try {
      final exactGranted = await android?.requestExactAlarmsPermission();
      debugPrint('[MediTrack] Permission alarmes exactes: $exactGranted');
    } catch (e) {
      debugPrint('[MediTrack] Permission alarmes exactes erreur: $e');
    }

    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: _channelDescription,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ),
    );

    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        _alarmChannelId,
        _alarmChannelName,
        description: _alarmChannelDescription,
        importance: Importance.max,
        playSound: true,
        sound: _alarmSound,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 1000, 500, 1000, 500, 1000]),
      ),
    );

    _initialized = true;
  }

  static Future<void> _setLocalTimeZone() async {
    try {
      final dynamic info = await FlutterTimezone.getLocalTimezone();
      final String name = info is String ? info : info.identifier as String;
      tz.setLocalLocation(tz.getLocation(name));
      debugPrint('[MediTrack] Fuseau horaire: $name');
    } catch (e) {
      debugPrint('[MediTrack] Impossible de détecter le fuseau horaire: $e');
    }
  }

  static Future<void> traiterReponse(NotificationResponse r) async {
    debugPrint(
      '[MediTrack] Réponse notif: actionId=${r.actionId}, payload=${r.payload}',
    );
    final tid = int.tryParse(r.payload ?? '');
    if (tid == null || tid <= 0) return;

    if (r.actionId == kActionPris) {
      try {
        final ok =
            await DatabaseHelper.instance.validerPrise(traitementId: tid);
        debugPrint('[MediTrack] Prise validée ($tid): $ok');
      } catch (e) {
        debugPrint('[MediTrack] Erreur validation prise ($tid): $e');
      }
    } else if (r.actionId == kActionArreter) {
      await MissedDoseAlarm.declarerManquee(tid);
    }
  }

  static NotificationDetails _detailsRappel() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.max,
      ),
    );
  }

  static NotificationDetails _detailsAlarme() {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        _alarmChannelId,
        _alarmChannelName,
        channelDescription: _alarmChannelDescription,
        importance: Importance.max,
        priority: Priority.max,
        category: AndroidNotificationCategory.alarm,
        visibility: NotificationVisibility.public,
        fullScreenIntent: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        playSound: true,
        sound: _alarmSound,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 1000, 500, 1000, 500, 1000]),
        ongoing: true,
        autoCancel: true,
        timeoutAfter: _dureeAlarmeMs,
        actions: const <AndroidNotificationAction>[
          AndroidNotificationAction(
            kActionPris,
            "J'ai pris ✓",
            cancelNotification: true,
            showsUserInterface: true,
          ),
          AndroidNotificationAction(
            kActionArreter,
            'Je ne prends pas ✗',
            cancelNotification: true,
            showsUserInterface: true,
          ),
        ],
      ),
    );
  }

  static Future<void> showTestNotification() async {
    await init();

    await _notifications.show(
      9999,
      'MediTrack',
      'Notification de test : tout fonctionne !',
      _detailsRappel(),
    );
  }

  static Future<void> showTestAlarm({int? traitementId}) async {
    await init();

    int tid = traitementId ?? 0;
    if (tid <= 0) {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.query('traitements', limit: 1);
      if (rows.isNotEmpty) {
        tid = rows.first['id'] as int;
      }
    }

    await _notifications.show(
      9998,
      'Alarme : heure du médicament',
      "Test d'alarme MediTrack (traitement #$tid)",
      _detailsAlarme(),
      payload: '$tid',
    );
  }

  static tz.TZDateTime _prochaine(DateTime t) {
    var cible = t;
    if (cible.isBefore(DateTime.now())) {
      cible = cible.add(const Duration(days: 1));
    }
    return tz.TZDateTime.from(cible, tz.local);
  }

  static Future<void> _planifier({
    required int id,
    required String titre,
    required String corps,
    required tz.TZDateTime quand,
    required NotificationDetails details,
    String? payload,
    AndroidScheduleMode mode = AndroidScheduleMode.exactAllowWhileIdle,
  }) async {
    Future<void> schedule(AndroidScheduleMode scheduleMode) {
      return _notifications.zonedSchedule(
        id,
        titre,
        corps,
        quand,
        details,
        androidScheduleMode: scheduleMode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload,
      );
    }

    try {
      await schedule(mode);
      debugPrint('[MediTrack] Notification $id programmée ($mode) : $quand');
    } on PlatformException catch (e) {
      if (e.code == 'exact_alarms_not_permitted') {
        debugPrint(
          '[MediTrack] ATTENTION : permission alarmes exactes refusée pour $id',
        );
        await schedule(AndroidScheduleMode.inexactAllowWhileIdle);
      } else {
        debugPrint('[MediTrack] ERREUR programmation $id : $e');
        rethrow;
      }
    }

    final attente = await _notifications.pendingNotificationRequests();
    debugPrint('[MediTrack] Notifications en attente : ${attente.length}');
  }

  static Future<void> scheduleReminder({
    required int id_t,
    required String nom,
    required String dosage,
    required String nom_trait,
    required DateTime heur_prise,
    bool stockFaible = false,
  }) async {
    await init();

    final remarque = stockFaible ? ' - Attention : stock faible !' : '';

    await _planifier(
      id: _rappelOffset + id_t,
      titre: "Bientôt l'heure - $nom_trait",
      corps: '$nom - $dosage dans $minutesAvant minutes.$remarque',
      quand: _prochaine(heur_prise.subtract(Duration(minutes: minutesAvant))),
      details: _detailsRappel(),
      payload: '$id_t',
    );

    await _planifier(
      id: id_t,
      titre: 'Heure du médicament - $nom_trait',
      corps: "$nom - $dosage : c'est l'heure de la prise !$remarque",
      quand: _prochaine(heur_prise),
      details: _detailsAlarme(),
      payload: '$id_t',
      mode: AndroidScheduleMode.alarmClock,
    );
  }

  static Future<void> cancelRappel(int idT) async {
    await _notifications.cancel(idT);
    await _notifications.cancel(_rappelOffset + idT);
  }

  static Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }
}