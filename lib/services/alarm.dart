import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz_data;
import '../domain/models/traitement_model.dart';
import '../domain/models/medicament_model.dart';

class AlarmService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz_data.initializeTimeZones();

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings =
        InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings);

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
  }

  static Future<void> programmerAlarmeTraitement({
    required TraitementModel traitement,
    required MedicamentModel medicament,
  }) async {
    final int notificationId = traitement.id ?? 0;

    // Extraire heure et minutes depuis heurePrise (ex: "08:30")
    final List<String> partiesHeure = traitement.heurePrise.split(':');
    final int heure = int.parse(partiesHeure[0]);
    final int minute = int.parse(partiesHeure[1]);

    final tz.TZDateTime maintenant = tz.TZDateTime.now(tz.local);
    tz.TZDateTime dateProgramme = tz.TZDateTime(
      tz.local,
      maintenant.year,
      maintenant.month,
      maintenant.day,
      heure,
      minute,
    );

    if (dateProgramme.isBefore(maintenant)) {
      dateProgramme = dateProgramme.add(const Duration(days: 1));
    } 

    String titreNotification = 'Rappel : ${medicament.nom}';
    String messageNotification =
        'Prendre ${medicament.dosage} (${medicament.forme})';

    if (medicament.isStockCritique()) {
      messageNotification += ' - Attention : stock faible !';
    }

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'alarm_channel',
      'Alarmes Médicaments',
      channelDescription: 'Rappel pour prendre le médicament',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const NotificationDetails details =
        NotificationDetails(android: androidDetails);

    await _plugin.zonedSchedule(
      notificationId,
      titreNotification,
      messageNotification,
      dateProgramme,
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  static Future<void> annulerAlarme(int idTraitement) async {
    await _plugin.cancel(idTraitement);
  }
}