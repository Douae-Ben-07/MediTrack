import 'dart:ui';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:flutter/foundation.dart';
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

    final today = DateTime(now.year, now.month, now.day);

    // L'heure prévue de la dose d'aujourd'hui.
    final prevue = DateTime(today.year, today.month, today.day, hh, mm);

    final debut = _parseDate(r['date_debut']?.toString());
    final fin = _parseDate(r['date_fin']?.toString());

    final actif =
        (debut == null || !today.isBefore(debut)) &&
        (fin == null || !today.isAfter(fin));

    if (actif) {
      // Enregistrer MANQUE une seule fois pour cette dose.
      // Si elle est déjà PRIS ou RETARD, aucun nouveau log.
      final enregistre = await DatabaseHelper.instance.enregistrerDoseManquee(
        traitementId: tid,
        tempsRetardMax: kDelaiMaxMinutes,
        datePrevue: prevue,
      );

      // Envoyer le SMS uniquement si MANQUE vient d'être enregistré.
      if (enregistre) {
        final contact = '${r['contact_urgence'] ?? ''}'.trim();

        if (contact.isNotEmpty) {
          final patient = '${r['nom_complet'] ?? 'Le patient'}';

          final nom = '${r['nom'] ?? ''}';
          final dosage = '${r['dosage'] ?? ''}';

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
      }
    }

    // Reprogrammer pour demain tant que le traitement est actif.
    if (fin == null || today.isBefore(fin)) {
      await MissedDoseAlarm.schedule(
        traitementId: tid,
        heurePrevue: prevue.add(const Duration(days: 1)),
      );
    }
  } catch (e) {
    debugPrint('Erreur missedDoseCallback: $e');
  }
}
