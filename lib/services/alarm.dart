import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';

import '../domain/models/medicament_model.dart';
import '../domain/models/traitement_model.dart';
import 'missed_dose_alarm.dart';
import 'notification_service.dart';

// Façade utilisee par l'interface. Toute la logique (alarme, rappel,
// boutons) est dans NotificationService, pour eviter deux plugins qui
// s'ecrasent l'un l'autre (meme id, callbacks perdus).
class AlarmService {
  static Future<void> init() async {
    await NotificationService.init();
    await MissedDoseAlarm.init(); // alarme "dose manquee" (SMS apres 30 min)
  }

  static Future<void> programmerAlarmeTraitement({
    required TraitementModel traitement,
    required MedicamentModel medicament,
  }) async {
    final int id = traitement.id ?? 0;

    // Heure de prise (ex: "08:30").
    final List<String> parties = traitement.heurePrise.split(':');
    final int heure = int.parse(parties[0]);
    final int minute = int.parse(parties[1]);

    final DateTime maintenant = DateTime.now();
    final DateTime heurePrise = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day,
      heure,
      minute,
    );

    await NotificationService.scheduleReminder(
      id_t: id,
      nom: medicament.nom,
      dosage: '${medicament.dosage} (${medicament.forme})',
      nom_trait: medicament.nom,
      heur_prise: heurePrise,
      stockFaible: medicament.isStockCritique(),
    );

    // SMS au tuteur si la dose n'est pas prise 30 min après l'heure prevue.
    await MissedDoseAlarm.schedule(traitementId: id, heurePrevue: heurePrise);
  }

  static Future<void> annulerAlarme(int idTraitement) async {
    await NotificationService.cancelRappel(idTraitement);
    await AndroidAlarmManager.cancel(MissedDoseAlarm.alarmId(idTraitement));
  }
}