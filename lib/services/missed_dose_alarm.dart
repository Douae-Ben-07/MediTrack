import 'dart:ui';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:telephony_sms/telephony_sms.dart';
import 'package:meditrack/data/database_helper.dart';

const int kDelaiMaxMinutes = 30;
const int _alarmBase = 500000;

DateTime? _parseDate(String? s) {
  if (s == null || s.isEmpty) return null;

  final p = s.split('/');
  if (p.length != 3) return null;

  final j = int.tryParse(p[0]);
  final m = int.tryParse(p[1]);
  final a = int.tryParse(p[2]);

  if (j == null || m == null || a == null) return null;

  return DateTime(a, m, j);
}

class MissedDoseAlarm {
  static int alarmId(int traitementId) => _alarmBase + traitementId;

  static Future<void> init() async {
    await AndroidAlarmManager.initialize();
  }

  /// Demander la permission SMS lorsque l'application est ouverte.
  static Future<bool> demanderPermissionSms() async {
    return await TelephonySMS().requestPermission();
  }

  /// Programmer une alarme après le délai de 30 minutes.
  static Future<void> schedule({
    required int traitementId,
    required DateTime heurePrevue,
  }) async {
    var quand = heurePrevue.add(const Duration(minutes: kDelaiMaxMinutes));

    final now = DateTime.now();

    while (quand.isBefore(now)) {
      quand = quand.add(const Duration(days: 1));
    }

    await AndroidAlarmManager.oneShotAt(
      quand,
      alarmId(traitementId),
      missedDoseCallback,
      exact: true,
      wakeup: true,
      allowWhileIdle: true,
      rescheduleOnReboot: true,
    );
  }

  /// L'utilisateur touche "Je ne prends pas" sur l'alarme : la dose est
  /// enregistrée MANQUE tout de suite (historique), mais le SMS au tuteur
  /// part seulement 30 minutes après l'heure prévue (missedDoseCallback).
  static Future<void> declarerManquee(int tid) async {
    try {
      final db = await DatabaseHelper.instance.database;
      final rows = await db.rawQuery(
        '''
        SELECT t.heure_prise, m.nom, m.dosage, m.contact_urgence, u.nom_complet
        FROM traitements t
        INNER JOIN medicaments m ON t.medicament_id = m.id
        LEFT JOIN users u ON m.user_id = u.id
        WHERE t.id = ?
      ''',
        [tid],
      );
      if (rows.isEmpty) return;
      final r = rows.first;

      final parts = '${r['heure_prise'] ?? ''}'.split(':');
      final hh = parts.length == 2 ? int.tryParse(parts[0]) : null;
      final mm = parts.length == 2 ? int.tryParse(parts[1]) : null;
      if (hh == null || mm == null) return;

      // Dose concernée = la plus récente heure prévue déjà passée.
      final now = DateTime.now();
      var prevue = DateTime(now.year, now.month, now.day, hh, mm);
      if (prevue.isAfter(now)) prevue = prevue.subtract(const Duration(days: 1));

      await DatabaseHelper.instance.enregistrerDoseManquee(
        traitementId: tid,
        tempsRetardMax: kDelaiMaxMinutes,
        datePrevue: prevue,
      );

      // Mémoriser que le bouton a été touché : le SMS partira à +30 min.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_cleBouton(tid, prevue), true);
    } catch (e) {
      debugPrint('Erreur declarerManquee: $e');
    }
  }
}

String _cleBouton(int tid, DateTime prevue) =>
    'pas_pris_${tid}_${prevue.year}${prevue.month}${prevue.day}';

/// Appelée 30 minutes après l'heure prévue. Enregistre MANQUE si besoin, puis
/// envoie le SMS au tuteur dans 2 cas :
///  - MANQUE vient d'être enregistré maintenant (rien n'a été fait) ;
///  - l'utilisateur avait touché "Je ne prends pas" (MANQUE déjà enregistré).
/// Si la dose est PRIS / RETARD : aucun SMS.
Future<void> _manquerEtPrevenir(
  int tid,
  DateTime prevue,
  Map<String, Object?> r,
) async {
  final enregistre = await DatabaseHelper.instance.enregistrerDoseManquee(
    traitementId: tid,
    tempsRetardMax: kDelaiMaxMinutes,
    datePrevue: prevue,
  );

  final prefs = await SharedPreferences.getInstance();
  await prefs.reload(); // valeur écrite depuis un autre isolate
  final cle = _cleBouton(tid, prevue);
  final boutonTouche = prefs.getBool(cle) ?? false;
  if (boutonTouche) await prefs.remove(cle);

  if (!enregistre && !boutonTouche) return;

  final contact = '${r['contact_urgence'] ?? ''}'.trim();
  if (contact.isEmpty) return;

  final patient = '${r['nom_complet'] ?? 'Le patient'}';
  final nom = '${r['nom'] ?? ''}';
  final dosage = '${r['dosage'] ?? ''}';
  final heure = '${r['heure_prise'] ?? ''}';

  try {
    await TelephonySMS().sendSMS(
      phone: contact,
      message:
          'MediTrack : $patient n a pas pris $nom ($dosage) '
          'prevu a $heure. Merci de le/la contacter.',
    );
  } catch (e) {
    debugPrint('Erreur envoi SMS: $e');
  }
}

@pragma('vm:entry-point')
Future<void> missedDoseCallback(int id) async {
  DartPluginRegistrant.ensureInitialized();

  final tid = id - _alarmBase;

  try {
    final db = await DatabaseHelper.instance.database;

    final rows = await db.rawQuery(
      '''
      SELECT
        t.heure_prise,
        m.nom,
        m.dosage,
        m.contact_urgence,
        m.date_debut,
        m.date_fin,
        u.nom_complet
      FROM traitements t
      INNER JOIN medicaments m ON t.medicament_id = m.id
      LEFT JOIN users u ON m.user_id = u.id
      WHERE t.id = ?
    ''',
      [tid],
    );

    // Si le médicament a été supprimé, arrêter.
    if (rows.isEmpty) return;

    final r = rows.first;

    final heure = '${r['heure_prise'] ?? ''}';
    final parts = heure.split(':');

    final hh = parts.length == 2 ? int.tryParse(parts[0]) : null;
    final mm = parts.length == 2 ? int.tryParse(parts[1]) : null;

    if (hh == null || mm == null) return;

    final now = DateTime.now();

    // L'alarme se déclenche 30 minutes APRÈS l'heure prévue. On remonte de
    // 30 minutes pour retrouver le bon jour (ex. dose à 23:50, alarme à
    // 00:20 : la dose concernée est celle d'hier).
    final base = now.subtract(const Duration(minutes: kDelaiMaxMinutes));
    final jourPrevu = DateTime(base.year, base.month, base.day);

    final prevue = DateTime(
      jourPrevu.year,
      jourPrevu.month,
      jourPrevu.day,
      hh,
      mm,
    );

    final debut = _parseDate(r['date_debut']?.toString());
    final fin = _parseDate(r['date_fin']?.toString());

    final actif =
        (debut == null || !jourPrevu.isBefore(debut)) &&
        (fin == null || !jourPrevu.isAfter(fin));

    if (actif) await _manquerEtPrevenir(tid, prevue, r);

    // Reprogrammer pour demain tant que le traitement est actif.
    if (fin == null || jourPrevu.isBefore(fin)) {
      await MissedDoseAlarm.schedule(
        traitementId: tid,
        heurePrevue: prevue.add(const Duration(days: 1)),
      );
    }
  } catch (e) {
    debugPrint('Erreur missedDoseCallback: $e');
  }
}
