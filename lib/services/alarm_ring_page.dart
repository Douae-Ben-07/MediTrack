//ecran d'alarme plein ecran (ouvert par la notification d'alarme).
import 'package:flutter/material.dart';
import 'package:meditrack/services/alarm_sound_player.dart';
import 'package:meditrack/services/notification_service.dart';

class AlarmRingPage extends StatefulWidget {
  const AlarmRingPage({super.key, required this.infos});
  final AlarmeInfos infos;

  @override
  State<AlarmRingPage> createState() => _AlarmRingPageState();
}

class _AlarmRingPageState extends State<AlarmRingPage> {
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    //Son immediat (flux ALARM : sonne meme en mode vibreur/silencieux).
    AlarmSoundPlayer.play(siPasDejaEnCours: true);
  }

  static const _txt = {
    'fr': {
      'titre': "C'est l'heure de votre médicament",
      'pris': "J'ai pris ✓",
      'non': 'Je ne prends pas ✗',
      'ok': 'Prise enregistrée',
      'deja': 'Déjà enregistrée comme manquée',
      'manq': 'Dose notée comme non prise',
    },
    'en': {
      'titre': 'Time for your medication',
      'pris': 'I took it ✓',
      'non': "I won't take it ✗",
      'ok': 'Dose recorded',
      'deja': 'Already recorded as missed',
      'manq': 'Dose marked as not taken',
    },
    'ar': {
      'titre': 'حان وقت دوائك',
      'pris': 'أخذت الدواء ✓',
      'non': 'لن آخذه ✗',
      'ok': 'تم تسجيل الجرعة',
      'deja': 'سُجّلت سابقاً كجرعة فائتة',
      'manq': 'تم تسجيل الجرعة كغير مأخوذة',
    },
  };

  String _t(String k) {
    final l = Localizations.localeOf(context).languageCode;
    return (_txt[l] ?? _txt['fr']!)[k]!;
  }

  Future<void> _repondre(bool pris) async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await NotificationService.repondre(widget.infos.tid, pris: pris);
    if (!mounted) return;
    setState(() => _message = pris ? (ok ? _t('ok') : _t('deja')) : _t('manq'));
    await Future.delayed(const Duration(milliseconds: 1400));
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final i = widget.infos;
    final hh = i.heure.hour.toString().padLeft(2, '0');
    final mm = i.heure.minute.toString().padLeft(2, '0');
    return PopScope(
      canPop: _message != null,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B7A4B),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.alarm, size: 96, color: Colors.white),
                const SizedBox(height: 12),
                Text('$hh:$mm',
                    style: const TextStyle(
                        fontSize: 56,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
                const SizedBox(height: 8),
                Text(_t('titre'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, color: Colors.white)),
                const SizedBox(height: 28),
                Text(i.nom,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
                const SizedBox(height: 6),
                Text(i.dosage,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, color: Colors.white70)),
                const SizedBox(height: 40),
                if (_message != null)
                  Text(_message!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: Colors.white))
                else ...[
                  SizedBox(
                    width: double.infinity,
                    height: 76,
                    child: ElevatedButton(
                      onPressed: _busy ? null : () => _repondre(true),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0B7A4B),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24))),
                      child: Text(_t('pris'),
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 64,
                    child: OutlinedButton(
                      onPressed: _busy ? null : () => _repondre(false),
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white, width: 2),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(24))),
                      child: Text(_t('non'),
                          style: const TextStyle(fontSize: 20)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
