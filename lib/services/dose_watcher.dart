import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:telephony_sms/telephony_sms.dart';
import 'package:meditrack/data/database_helper.dart';
import 'package:meditrack/presentation/screens/auth/register_screen.dart'
    show AuthStore;
import 'package:meditrack/presentation/screens/medicaments/add_medicament_screen.dart'
    show MedicamentStore;
import 'package:meditrack/presentation/notification/notification_screen.dart'
    show NotificationInboxStore, NotificationType;

class DoseWatcher {
  static const int delaiMaxMinutes = 30;
  static Timer? _timer;
  static bool _running = false;
  static final Set<String> _rappelsVus = {};

  static void start() {
    stop();
    check();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) => check());
  }

  static void stop() {
    _timer?.cancel();
    _timer = null;
  }

  static DateTime? _parseDate(String? s) {
    if (s == null || s.isEmpty) return null;
    final p = s.split('/');
    if (p.length != 3) return null;
    final j = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    final a = int.tryParse(p[2]);
    if (j == null || m == null || a == null) return null;
    return DateTime(a, m, j);
  }

  static bool _memeJour(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static Future<void> check() async {
    if (_running) return;
    _running = true;
    try {
      final db = await DatabaseHelper.instance.database;
      final userId = await MedicamentStore.instance.resolveActiveUserId(db);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final patient = AuthStore.instance.currentUser?.nom ?? 'Le patient';

      final meds = await DatabaseHelper.instance.getMedicamentsByUser(userId);

      for (final m in meds) {
        final debut = _parseDate(m['date_debut']?.toString());
        final fin = _parseDate(m['date_fin']?.toString());
        if (debut != null && today.isBefore(debut)) continue;
        if (fin != null && today.isAfter(fin)) continue;

        final medId = m['id'] as int;
        final nom = '${m['nom'] ?? ''}';
        final dosage = '${m['dosage'] ?? ''}';
        final contact = '${m['contact_urgence'] ?? ''}'.trim();

        final traitements =
            await DatabaseHelper.instance.getTraitementsByMedicament(medId);

        for (final t in traitements) {
          final tid = t['id'] as int;
          final heure = '${t['heure_prise'] ?? ''}';
          final parts = heure.split(':');
          if (parts.length != 2) continue;
          final hh = int.tryParse(parts[0]);
          final mm = int.tryParse(parts[1]);
          if (hh == null || mm == null) continue;

          final prevue = DateTime(today.year, today.month, today.day, hh, mm);
          if (now.isBefore(prevue)) continue;

          final logs = await DatabaseHelper.instance.getPrisesByTraitement(tid);
          final dejaTraite = logs.any((l) {
            final d = DateTime.tryParse('${l['date_heure']}');
            return d != null && _memeJour(d.toLocal(), today);
          });
          if (dejaTraite) continue;

          final retard = now.difference(prevue).inMinutes;

          if (retard < delaiMaxMinutes) {
            final cle = 'rappel-$tid-${today.toIso8601String()}';
            if (_rappelsVus.add(cle)) {
              NotificationInboxStore.instance.add(
                type: NotificationType.rappel,
                title: 'Heure de la prise',
                message: '$nom ($dosage) — $heure',
                time: heure,
              );
            }
            continue;
          }

          // Dose manquee : on la note d'abord (evite les SMS en double).
          await DatabaseHelper.instance.insertPriseLog(
            tid,
            'MANQUE',
            tempsRetardMax: delaiMaxMinutes,
            dateHeure: prevue,
          );

          NotificationInboxStore.instance.add(
            type: NotificationType.priseOubliee,
            title: 'Prise oubliée',
            message: "$nom ($dosage) prévue à $heure n'a pas été prise.",
            time: heure,
          );

          if (contact.isNotEmpty) {
            await _envoyerSms(
              contact,
              "MediTrack : $patient n'a pas pris $nom ($dosage) "
              "prévu à $heure. Merci de le/la contacter.",
            );
          }
        }
      }
    } catch (e, st) {
      debugPrint('Erreur DoseWatcher: $e\n$st');
    } finally {
      _running = false;
    }
  }

  static Future<void> _envoyerSms(String phone, String message) async {
  try {
    final sms = TelephonySMS();
    final granted = await sms.requestPermission();
    if (!granted) {
      debugPrint('Permission SMS refusée');
      return;
    }
    await sms.sendSMS(phone: phone, message: message);
  } catch (e) {
    debugPrint('Erreur envoi SMS: $e');
  }
}
}