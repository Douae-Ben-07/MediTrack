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

/// Identifiants des boutons de l'alarme.
const String kActionPris = 'PRIS';
const String kActionArreter = 'ARRETER';

/// Appelée quand l'utilisateur touche un bouton de la notification alors que
/// l'application est fermée ou en arrière-plan.
@pragma('vm:entry-point')
void notificationTapBackground(NotificationResponse response) async {
  DartPluginRegistrant.ensureInitialized();
  await NotificationService.traiterReponse(response);
}

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  // Rappel normal, quelques minutes AVANT l'heure.
  static const _channelId = 'mediTrack_rappels';
  static const _channelName = 'Rappels MediTrack';
  static const _channelDescription = "Rappel avant l'heure de prise";

  // Alarme, à l'heure EXACTE. Nouvel identifiant : un channel Android ne peut
  // plus être modifié après sa création (son, importance...).
  static const _alarmChannelId = 'mediTrack_alarme_v3';
  static const _alarmChannelName = 'Alarme médicament';
  static const _alarmChannelDescription =
      "Alarme sonore à l'heure de prise du médicament";

  /// Son d'alarme LONG (2 minutes de bips) : fichier
  /// android/app/src/main/res/raw/alarm_loop.wav (sans extension ici).
  /// Le son du téléphone ne dure que 2-3 secondes ; celui-ci sonne jusqu'à
  /// ce que l'utilisateur touche la notification / un bouton.
  static const _alarmSound = RawResourceAndroidNotificationSound('alarm_loop');

  /// Minutes entre le rappel et l'alarme.
  static const int minutesAvant = 10;

  /// L'alarme s'arrête toute seule après ce délai (ms).
  static const int _dureeAlarmeMs = 120000;

  /// id du rappel = _rappelOffset + id du traitement.
  /// id de l'alarme = id du traitement.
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

    await android?.requestNotificationsPermission();
    try {
      await android?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('Permission alarmes exactes: $e');
    }

    // Channel de l'alarme : son d'alarme du téléphone + vibration.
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
    } catch (e) {
      debugPrint('Impossible de détecter le fuseau horaire: $e');
    }
  }

  // ---------------------------------------------------------------------
  // Réponse de l'utilisateur (bouton "J'ai pris" / "Arrêter")
  // ---------------------------------------------------------------------

  /// Le payload de la notification contient l'id du traitement.
  /// "J'ai pris" : enregistre la prise et diminue le stock du médicament
  /// (DatabaseHelper.validerPrise). Si la prise est enregistrée, l'alarme
  /// "dose manquée" (SMS au tuteur) ne fera rien : la dose existe déjà.
  static Future<void> traiterReponse(NotificationResponse r) async {
    final tid = int.tryParse(r.payload ?? '');
    if (tid == null) return;

    if (r.actionId == kActionPris) {
      try {
        final ok =
            await DatabaseHelper.instance.validerPrise(traitementId: tid);
        debugPrint('Prise validée depuis la notification ($tid): $ok');
      } catch (e) {
        debugPrint('Erreur validation prise ($tid): $e');
      }
    } else if (r.actionId == kActionArreter) {
      // "Je ne prends pas" : dose MANQUE tout de suite + SMS au tuteur.
      await MissedDoseAlarm.declarerManquee(tid);
    }
    // Sans bouton (simple toucher) : rien n'est enregistré ; si la dose n'est
    // pas prise dans les 30 min, MissedDoseAlarm s'en charge.
  }

  // ---------------------------------------------------------------------
  // Détails des notifications
  // ---------------------------------------------------------------------

  static NotificationDetails _detailsRappel() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.max,
        priority: Priority.high,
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
        fullScreenIntent: true, // allume l'écran et s'affiche par-dessus
        audioAttributesUsage: AudioAttributesUsage.alarm,
        playSound: true,
        sound: _alarmSound,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 1000, 500, 1000, 500, 1000]),
        ongoing: true, // ne peut pas être balayée par erreur
        autoCancel: true, // toucher la notification l'arrête
        timeoutAfter: _dureeAlarmeMs, // s'arrête seule après 2 minutes
        // FLAG_INSISTENT : le son se répète jusqu'à l'arrêt.
        additionalFlags: Int32List.fromList(<int>[4]),
        actions: const <AndroidNotificationAction>[
          AndroidNotificationAction(
            kActionPris,
            "J'ai pris ✓",
            cancelNotification: true,
          ),
          AndroidNotificationAction(
            kActionArreter,
            'Je ne prends pas ✗',
            cancelNotification: true,
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------
  // Tests rapides (sans attendre l'heure)
  // ---------------------------------------------------------------------

  static Future<void> showTestNotification() async {
    await init();

    await _notifications.show(
      9999,
      'MediTrack',
      'Notification de test : tout fonctionne !',
      _detailsRappel(),
    );
  }

  /// Affiche tout de suite une alarme pour tester le son et les boutons.
  /// [traitementId] doit exister dans la base pour tester "J'ai pris".
  static Future<void> showTestAlarm({int traitementId = 0}) async {
    await init();

    await _notifications.show(
      9998,
      'Alarme : heure du médicament',
      "Test d'alarme MediTrack",
      _detailsAlarme(),
      payload: '$traitementId',
    );
  }

  // ---------------------------------------------------------------------
  // Programmation
  // ---------------------------------------------------------------------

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
  }) async {
    Future<void> schedule(AndroidScheduleMode mode) {
      return _notifications.zonedSchedule(
        id,
        titre,
        corps,
        quand,
        details,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time, // chaque jour
        payload: payload,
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

  /// Programme, chaque jour :
  ///  1. un rappel NORMAL [minutesAvant] minutes avant l'heure ;
  ///  2. une ALARME sonore à l'heure exacte (boutons "J'ai pris" / "Arrêter").
  ///
  /// [id_t] est l'id du traitement. Reprogrammer le même traitement remplace
  /// les anciennes notifications (pas de doublon).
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

    // 1. Rappel avant l'heure.
    await _planifier(
      id: _rappelOffset + id_t,
      titre: "Bientôt l'heure - $nom_trait",
      corps: '$nom - $dosage dans $minutesAvant minutes.$remarque',
      quand: _prochaine(heur_prise.subtract(Duration(minutes: minutesAvant))),
      details: _detailsRappel(),
      payload: '$id_t',
    );

    // 2. Alarme à l'heure exacte.
    await _planifier(
      id: id_t,
      titre: 'Heure du médicament - $nom_trait',
      corps: "$nom - $dosage : c'est l'heure de la prise !$remarque",
      quand: _prochaine(heur_prise),
      details: _detailsAlarme(),
      payload: '$id_t',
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