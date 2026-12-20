// lib/services/notification_service.dart
// ignore_for_file: non_constant_identifier_names
import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:meditrack/data/database_helper.dart';
import 'package:meditrack/services/alarm_ring_page.dart';
import 'package:meditrack/services/alarm_sound_player.dart';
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

  static const _channelId = 'mediTrack_rappels';
  static const _channelName = 'Rappels MediTrack';
  static const _channelDescription = "Rappel avant l'heure de prise";

  //true =le SON est jou par le systeme (canal de notification, instantane s'arete quand la notification est fermre) -> recommander
//false = ancien mode : son joue par AlarmSoundPlayer (audioplayers)
  static const bool _sonSysteme = false;
  static const _sonRaw = 'alarm_loop'; 

  //a donner a MaterialApp(navigatorKey: ...) pour ouvrir l'ecran d'alarme
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static const _alarmChannelId =
      _sonSysteme ? 'mediTrack_alarme_v6s' : 'mediTrack_alarme_v6a';
  static const _alarmChannelName = 'Alarme médicament';
  static const _alarmChannelDescription =
      "Alarme sonore à l'heure de prise du médicament";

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

    await android?.requestNotificationsPermission();
    try {
      await android?.requestExactAlarmsPermission();
    } catch (e) {
      debugPrint('Permission alarmes exactes: $e');
    }

    //Channel de l'alarme: playSound:false (le son est joue par
    //AlarmSoundPlayer avec le stream ALARM qui n'est pas coupe par le mode silencieux / vibreur)
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        _alarmChannelId,
        _alarmChannelName,
        description: _alarmChannelDescription,
        importance: Importance.max,
        playSound: _sonSysteme,
        sound: _sonSysteme
            ? const RawResourceAndroidNotificationSound(_sonRaw)
            : null,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 1000, 500, 1000, 500, 1000]),
      ),
    );

    try {
      final exact = await android?.canScheduleExactNotifications();
      debugPrint(
        '[MediTrack] init : fuseau Dart=${tz.local.name}, '
        'décalage appareil=${DateTime.now().timeZoneOffset}, '
        'alarmes exactes autorisées=$exact',
      );
    } catch (e) {
      debugPrint('[MediTrack] diagnostic init: $e');
    }

    _initialized = true;

    // App ouverte (dmarrage a froid) depuis l'alarme /un bouton
    if (!_lancementTraite) {
      _lancementTraite = true;
      try {
        final d = await _notifications.getNotificationAppLaunchDetails();
        final resp = d?.notificationResponse;
        if ((d?.didNotificationLaunchApp ?? false) && resp != null) {
          debugPrint('[MediTrack] lancée depuis notification: '
              'action=${resp.actionId} payload=${resp.payload}');
          unawaited(traiterReponse(resp, demarrageFroid: true));
        }
      } catch (e) {
        debugPrint('[MediTrack] launchDetails: $e');
      }
    }
  }

  static bool _lancementTraite = false;
  static bool _pageOuverte = false;

  //On programme toujours en UTC :l'instant est calcule par le telephone (DateTime locale -> instant exact) donc aucun decalage possible du a la base de fuseaux horaires de Dart 
  static Future<void> _setLocalTimeZone() async {
    tz.setLocalLocation(tz.UTC);
    try {
      final dynamic info = await FlutterTimezone.getLocalTimezone();
      final String name = info is String ? info : info.identifier as String;
      debugPrint('[MediTrack] fuseau du téléphone : $name');
    } catch (e) {
      debugPrint('Impossible de détecter le fuseau horaire: $e');
    }
  }

  static Future<void> traiterReponse(NotificationResponse r,
      {bool demarrageFroid = false}) async {
    debugPrint('[MediTrack] réponse notification: action=${r.actionId} '
        'type=${r.notificationResponseType} payload=${r.payload}');
    final infos = AlarmeInfos.parse(r.payload);
    if (infos == null) return;

    if (r.actionId == kActionPris) {
      await repondre(infos.tid, pris: true);
    } else if (r.actionId == kActionArreter) {
      await repondre(infos.tid, pris: false);
    } else if (infos.complet) {
      //Appui sur la notification / ouverture plein ecran -> écran d'alarme
      unawaited(_ouvrirEcranAlarme(infos, delai: demarrageFroid));
    }
  }

  //Coupe l'alarme (son + notification) SANS perdre la repetition de demain
  static Future<void> arreterAlarme(AlarmeInfos infos) async {
    try {
      await AlarmSoundPlayer.stop();
    } catch (_) {}
    try {
      //cancel(id) supprime aussi la repeetition programme-> on reprogramme
      await _notifications.cancel(infos.tid);
    } catch (e) {
      debugPrint('[MediTrack] cancel: $e');
    }
    if (infos.complet) {
      try {
        await _planifierAlarme(infos);
      } catch (e) {
        debugPrint('[MediTrack] reprogrammation alarme: $e');
      }
    }
  }

  //true = enregistre false = deja enregistre (ex; deja "manque" à +30 min)
  static Future<bool> repondre(int tid, {required bool pris}) async {
    await AlarmSoundPlayer.marquerRepondue(tid);
    await arreterAlarme(AlarmeInfos.minimal(tid));
    if (pris) {
      try {
        final ok =
            await DatabaseHelper.instance.validerPrise(traitementId: tid);
        debugPrint('[MediTrack] "J\'ai pris" ($tid) -> $ok');
        return ok;
      } catch (e) {
        debugPrint('[MediTrack] Erreur validation prise ($tid): $e');
        return false;
      }
    }
    try {
      await MissedDoseAlarm.declarerManquee(tid);
      debugPrint('[MediTrack] "Je ne prends pas" ($tid) -> manquée');
      return true;
    } catch (e) {
      debugPrint('[MediTrack] Erreur manquée ($tid): $e');
      return false;
    }
  }

  static Future<void> ouvrirEcranAlarmeTest(AlarmeInfos i) =>
      _ouvrirEcranAlarme(i, delai: false);

  static Future<void> _ouvrirEcranAlarme(AlarmeInfos i,
      {required bool delai}) async {
    if (_pageOuverte) return;
    if (delai) await Future.delayed(const Duration(seconds: 2));
    for (var n = 0; n < 40; n++) {
      final nav = navigatorKey.currentState;
      if (nav != null) {
        _pageOuverte = true;
        nav
            .push(MaterialPageRoute(
              fullscreenDialog: true,
              builder: (_) => AlarmRingPage(infos: i),
            ))
            .whenComplete(() => _pageOuverte = false);
        return;
      }
      await Future.delayed(const Duration(milliseconds: 500));
    }
    debugPrint('[MediTrack] navigatorKey non branché sur MaterialApp !');
  }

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
        fullScreenIntent: true,
        audioAttributesUsage: AudioAttributesUsage.alarm,
        playSound: _sonSysteme,
        sound: _sonSysteme
            ? const RawResourceAndroidNotificationSound(_sonRaw)
            : null,
        enableVibration: true,
        vibrationPattern: Int64List.fromList([0, 1000, 500, 1000, 500, 1000]),
        ongoing: true,
        autoCancel: false,
        timeoutAfter: _dureeAlarmeMs,
        additionalFlags: Int32List.fromList(<int>[4]),
        actions: const <AndroidNotificationAction>[
          AndroidNotificationAction(
            kActionPris,
            "J'ai pris ✓",
            showsUserInterface: true,
            cancelNotification: true,
          ),
          AndroidNotificationAction(
            kActionArreter,
            'Je ne prends pas ✗',
            showsUserInterface: true,
            cancelNotification: true,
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

  static Future<void> showTestAlarm({int traitementId = 0}) async {
    await init();
    await _notifications.show(
      9998,
      'Alarme : heure du médicament',
      "Test d'alarme MediTrack",
      _detailsAlarme(),
      payload: AlarmeInfos(traitementId, 'Test', '1 comprimé', 'Test',
              DateTime.now())
          .encode(),
    );
    if (!_sonSysteme) await AlarmSoundPlayer.play(siPasDejaEnCours: true);
  }

  //[t] est une heure LOCALE du telephone. Retourne le meme instant (en UTC) aujourd'hui si l'heure n'est pas passée sinon demain
  static tz.TZDateTime _prochaine(DateTime t) {
    var cible = t;
    if (!cible.isAfter(DateTime.now())) {
      cible = cible.add(const Duration(days: 1));
    }
    return tz.TZDateTime.from(cible, tz.UTC);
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
        matchDateTimeComponents: DateTimeComponents.time,
        payload: payload,
      );
    }

    try {
      await schedule(mode);
      debugPrint(
        '[MediTrack] Notification $id programmée ($mode) : $quand '
        '(UTC : ${quand.toUtc()})',
      );
    } on PlatformException catch (e) {
      if (e.code == 'exact_alarms_not_permitted') {
        debugPrint(
          '[MediTrack] ATTENTION : permission "Alarmes et rappels" refusée, '
          'programmation NON exacte pour $id : $quand',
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

    final infos = AlarmeInfos(id_t, nom, dosage, nom_trait, heur_prise,
        remarque: remarque);
    await _planifierAlarme(infos);

    //Ancien mode seulement: sonnerie via AlarmManager (plus lente à demarrer)
    if (!_sonSysteme) {
      await AlarmSoundPlayer.planifier(idTraitement: id_t, heure: heur_prise);
    }
  }

  static Future<void> _planifierAlarme(AlarmeInfos i) {
    return _planifier(
      id: i.tid,
      titre: 'Heure du médicament - ${i.nomTrait}',
      corps: "${i.nom} - ${i.dosage} : c'est l'heure de la prise !${i.remarque}",
      quand: _prochaine(i.heure),
      details: _detailsAlarme(),
      payload: i.encode(),
      mode: AndroidScheduleMode.alarmClock,
    );
  }

  static Future<void> cancelRappel(int idT) async {
    await _notifications.cancel(idT);
    await _notifications.cancel(_rappelOffset + idT);
    await AlarmSoundPlayer.annuler(idT);
  }

  static Future<void> cancelAll() async {
    await _notifications.cancelAll();
  }
}
//Donnees portes par la notification d'alarme (payload)
class AlarmeInfos {
  AlarmeInfos(this.tid, this.nom, this.dosage, this.nomTrait, this.heure,
      {this.remarque = ''})
      : complet = true;
  AlarmeInfos.minimal(this.tid)
      : nom = '',
        dosage = '',
        nomTrait = '',
        heure = DateTime.now(),
        remarque = '',
        complet = false;

  final int tid;
  final String nom, dosage, nomTrait, remarque;
  final DateTime heure;
  final bool complet;

  String _c(String s) => s.replaceAll('|', ' ');

  String encode() {
    final hh = heure.hour.toString().padLeft(2, '0');
    final mm = heure.minute.toString().padLeft(2, '0');
    return '$tid|${_c(nom)}|${_c(dosage)}|${_c(nomTrait)}|$hh:$mm|${_c(remarque)}';
  }

  static AlarmeInfos? parse(String? p) {
    if (p == null || p.isEmpty) return null;
    final s = p.split('|');
    final tid = int.tryParse(s[0]);
    if (tid == null) return null;
    if (s.length < 5) return AlarmeInfos.minimal(tid);
    final hm = s[4].split(':');
    final now = DateTime.now();
    final h = DateTime(now.year, now.month, now.day,
        int.tryParse(hm[0]) ?? 8, int.tryParse(hm.length > 1 ? hm[1] : '0') ?? 0);
    return AlarmeInfos(tid, s[1], s[2], s[3], h,
        remarque: s.length > 5 ? s[5] : '');
  }
}
