import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TtsService {
  TtsService._internal();

  static final TtsService instance = TtsService._internal();

  factory TtsService() => instance;

  final FlutterTts flutterTts = FlutterTts();

  bool isInitialized = false;
  bool isSpeaking = false;
  String currentLanguage = 'fr-FR';

  static String codeTts(String langue) {
    switch (langue) {
      case 'ar':
        return 'ar-SA';
      case 'en':
        return 'en-US';
      default:
        return 'fr-FR';
    }
  }

  Future<void> init() async {
    if (isInitialized) {
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('app_language');
      if (saved != null && saved.isNotEmpty) {
        currentLanguage = saved.contains('-') ? saved : codeTts(saved);
      }
    } catch (_) {}

    await flutterTts.awaitSpeakCompletion(true);
    await flutterTts.setLanguage(currentLanguage);
    await flutterTts.setSpeechRate(0.5);
    await flutterTts.setVolume(1.0);
    await flutterTts.setPitch(1.0);

    flutterTts.setStartHandler(() {
      isSpeaking = true;
    });

    flutterTts.setCompletionHandler(() {
      isSpeaking = false;
    });

    flutterTts.setCancelHandler(() {
      isSpeaking = false;
    });

    flutterTts.setErrorHandler((message) {
      isSpeaking = false;
      debugPrint('Erreur TTS: $message');
    });

    isInitialized = true;
  }

  Future<void> changeLanguage(String languageCode) async {
    if (!isInitialized) {
      await init();
    }

    final code = languageCode.contains('-')
        ? languageCode
        : codeTts(languageCode);

    currentLanguage = code;
    await flutterTts.setLanguage(code);

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('app_language', code);
    } catch (_) {}
  }

  Future<void> speak(String text) async {
    if (!isInitialized) {
      await init();
    }

    final cleanText = text.trim();
    if (cleanText.isEmpty) {
      return;
    }

    await flutterTts.stop();
    isSpeaking = true;
    await flutterTts.speak(cleanText);
    isSpeaking = false;
  }

  Future<void> speakMedicamentReminder(
    String nomMedicament,
    String dose,
  ) async {
    String message;

    if (currentLanguage == 'ar-SA') {
      message = 'تذكير : حان وقت تناول الدواء $nomMedicament، الجرعة $dose';
    } else if (currentLanguage == 'en-US') {
      message =
          'Reminder: Please take your medicine $nomMedicament, dose $dose';
    } else {
      message = 'Rappel : Prenez votre médicament $nomMedicament, dose $dose';
    }

    await speak(message);
  }

  Future<void> speakAlarm(String message) async {
    await speak(message);
  }

  Future<void> stop() async {
    await flutterTts.stop();
    isSpeaking = false;
  }

  Future<void> pause() async {
    await flutterTts.pause();
  }
}