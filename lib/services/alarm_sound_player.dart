// lib/services/alarm_sound_player.dart
//
// Son d'alarme : stream ALARM d'Android (pas coupe par silencieux/vibreur),
// en boucle pendant 2 minutes au maximum, aretable depuis n'importe quel
// "isolate" (bouton de la notification, application ouverte, alarme en arriere-plan).
//
// Fonctionnement :
//- a l'heure de la prise, AndroidAlarmManager appelle [alarmRingCallback] (mme si l'application est ferme) -> le son demarre.
//- Le bouton "J'ai pris" / "Je ne prends pas" appelle [stop] : comme il s'exécute dans un AUTRE isolate, l'ordre d'arrêt passe par un port
// (IsolateNameServer) jusqu'à l'isolate qui joue le son.

import 'dart:async';
import 'dart:isolate';
import 'dart:ui';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const int _ringBase = 600000;

// Appele par AndroidAlarmManager a l'heure de la prise.
@pragma('vm:entry-point')
Future<void> alarmRingCallback(int id) async {
  DartPluginRegistrant.ensureInitialized();
  debugPrint('[MediTrack] alarmRingCallback id=$id');
  final tid = id - _ringBase;
  if (await AlarmSoundPlayer.doitIgnorer(tid)) return;
  await AlarmSoundPlayer.play(siPasDejaEnCours: true);
}

class AlarmSoundPlayer {
  static const String _assetKey = 'assets/sounds/alarm_loop.mp3';
  static const String _portName = 'meditrack_alarm_sound_port';

  // Duree maximale de la sonnerie.
  static const Duration dureeMax = Duration(minutes: 2);

  static AudioPlayer? _player;
  static ReceivePort? _port;
  static Timer? _timer;

  static int ringId(int idTraitement) => _ringBase + idTraitement;

  static String _jour() {
    final n = DateTime.now();
    return '${n.year}${n.month}${n.day}';
  }

  //Appele quand l'utilisateur a repondu ("J'ai pris" / "Je ne prends pas") :
  //la sonnerie de AlarmManager (qui peut arriver en retard) ne doit plus jouer aujourd'hui pour ce traitement.
  static Future<void> marquerRepondue(int tid) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString('ring_repondue_$tid', _jour());
    } catch (e) {
      debugPrint('[MediTrack] marquerRepondue: $e');
    }
  }

  //true si la sonnerie ne doit pas jouer (deja repondu, ou trop en retard)
  static Future<bool> doitIgnorer(int tid) async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.reload(); // valeurs ecrites par un autre isolate
      if (p.getString('ring_repondue_$tid') == _jour()) {
        debugPrint('[MediTrack] sonnerie ignorée : déjà répondu ($tid)');
        return true;
      }
      final hm = (p.getString('ring_heure_$tid') ?? '').split(':');
      if (hm.length == 2) {
        final n = DateTime.now();
        final prevue = DateTime(n.year, n.month, n.day,
            int.tryParse(hm[0]) ?? 0, int.tryParse(hm[1]) ?? 0);
        final retard = n.difference(prevue);
        if (retard > const Duration(minutes: 3)) {
          debugPrint('[MediTrack] sonnerie ignorée : trop en retard '
              '(${retard.inMinutes} min)');
          return true;
        }
      }
    } catch (e) {
      debugPrint('[MediTrack] doitIgnorer: $e');
    }
    return false;
  }

  //---------------Programmation--------------------

  //Fait sonner l'alarme chaque jour a [heure] (la date n'a pas d'importance,
  //seule l'heure compte). Reprogrammer le meme [idTraitement] remplace l'ancienne alarme.
  static Future<void> planifier({
    required int idTraitement,
    required DateTime heure,
  }) async {
    var quand = heure;
    final now = DateTime.now();
    while (!quand.isAfter(now)) {
      quand = quand.add(const Duration(days: 1));
    }

    try {
      final p = await SharedPreferences.getInstance();
      final hh = heure.hour.toString().padLeft(2, '0');
      final mm = heure.minute.toString().padLeft(2, '0');
      await p.setString('ring_heure_$idTraitement', '$hh:$mm');
    } catch (_) {}

    await AndroidAlarmManager.periodic(
      const Duration(days: 1),
      ringId(idTraitement),
      alarmRingCallback,
      startAt: quand,
      exact: true,
      wakeup: true,
      allowWhileIdle: true,
      rescheduleOnReboot: true,
    );
    debugPrint('[MediTrack] Sonnerie ${ringId(idTraitement)} programmée : $quand');
  }

  static Future<void> annuler(int idTraitement) async {
    await AndroidAlarmManager.cancel(ringId(idTraitement));
  }

  //------------- Lecture--------------

  static Future<bool> _dejaEnCours() async {
    if (_player != null) return true;
    final existant = IsolateNameServer.lookupPortByName(_portName);
    if (existant == null) return false;
    final reponse = ReceivePort();
    try {
      existant.send(reponse.sendPort);
      await reponse.first.timeout(const Duration(milliseconds: 500));
      return true;
    } catch (_) {
      return false;
    } finally {
      reponse.close();
    }
  }

  //[siPasDejaEnCours] : ne rien faire si le son est deja jouer (par un autre isolate ou celui-ci) -> evite le double son
  static Future<void> play({bool siPasDejaEnCours = false}) async {
    try {
      if (siPasDejaEnCours && await _dejaEnCours()) {
        debugPrint("[MediTrack] Son d'alarme déjà en cours, ignoré");
        return;
      }
      await _arreterLocalement();

      //Port d'arret: un autre isolate peut demander l'arret.
      IsolateNameServer.removePortNameMapping(_portName);
      final port = ReceivePort();
      IsolateNameServer.registerPortWithName(port.sendPort, _portName);
      port.listen((message) {
        if (message == 'stop') {
          _arreterLocalement();
        } else if (message is SendPort) {
          message.send('pong');
        }
      });
      _port = port;

      final player = AudioPlayer();
      await player.setAudioContext(AudioContext(
        android: AudioContextAndroid(
          isSpeakerphoneOn: true,
          stayAwake: true,
          contentType: AndroidContentType.sonification,
          usageType: AndroidUsageType.alarm, //ALARM stream
          audioFocus: AndroidAudioFocus.gain,
        ),
      ));
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(1.0);
      //on charge nous-memes le fichier (et on log le resultat) au lieu de laisser audioplayers resoudre le chemin
      final data = await rootBundle.load(_assetKey);
      debugPrint('[MediTrack] asset OK : ${data.lengthInBytes} octets');
      await player.play(BytesSource(data.buffer.asUint8List()));
      _player = player;

      //Arret automatique
      _timer = Timer(dureeMax, _arreterLocalement);

      debugPrint("[MediTrack] Son d'alarme démarré");
    } catch (e) {
      debugPrint('[MediTrack] Erreur AlarmSoundPlayer.play: $e');
    }
  }

  //Arrte le son ou qu'il soit jouer (cet isolate ou un autre)
  static Future<void> stop() async {
    try {
      final port = IsolateNameServer.lookupPortByName(_portName);
      port?.send('stop');
    } catch (e) {
      debugPrint('[MediTrack] Erreur envoi stop: $e');
    }
    await _arreterLocalement();
  }

  static Future<void> _arreterLocalement() async {
    _timer?.cancel();
    _timer = null;

    try {
      await _player?.stop();
      await _player?.dispose();
    } catch (e) {
      debugPrint('[MediTrack] Erreur arrêt du son: $e');
    }
    _player = null;

    if (_port != null) {
      IsolateNameServer.removePortNameMapping(_portName);
      _port!.close();
      _port = null;
    }
    debugPrint("[MediTrack] Son d'alarme arrêté");
  }
}
