import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:meditrack/services/alarm.dart';
import 'package:meditrack/services/notification_service.dart';
import 'package:meditrack/services/missed_dose_alarm.dart';
import 'package:meditrack/presentation/providers/auth_provider.dart';
import 'package:meditrack/presentation/providers/medicament_provider.dart';
import 'package:meditrack/presentation/screens/auth/login_screen.dart';

Future<void> main() async {
  // Initialise les bindings Flutter (nécessaire avant tout appel async).
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise EasyLocalization avant runApp (obligatoire).
  await EasyLocalization.ensureInitialized();

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('fr'),
        Locale('en'),
        Locale('ar'),
      ],
      path: 'assets/translations',
      fallbackLocale: const Locale('fr'),
      child: MultiProvider(
        providers: [
          // Provider pour l'authentification (état de session).
          ChangeNotifierProvider(create: (_) => AuthProvider()),

          // Provider pour la gestion des médicaments.
          ChangeNotifierProvider(create: (_) => MedicamentProvider()),
        ],
        child: const MediTrackApp(),
      ),
    ),
  );

  // Initialise les services en arrière-plan, après le lancement de l'app
  // (évite de bloquer le splash screen).
  await _initServices();
}

/// Initialise les services (alarmes, notifications, doses manquées).
/// Chaque service est isolé dans son propre try/catch pour qu'un échec
/// n'empêche pas les autres de démarrer.
Future<void> _initServices() async {
  // Service des alarmes de prise.
  try {
    await AlarmService.init();
  } catch (e) {
    debugPrint('Erreur init AlarmService: $e');
  }

  // Service des notifications locales.
  try {
    await NotificationService.init();
  } catch (e) {
    debugPrint('Erreur init NotificationService: $e');
  }

  // Service de détection des doses manquées.
  try {
    await MissedDoseAlarm.init();
  } catch (e) {
    debugPrint('Erreur init MissedDoseAlarm: $e');
  }
}

/// Widget racine de l'application MediTrack.
class MediTrackApp extends StatelessWidget {
  const MediTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Titre de l'application.
      title: 'MediTrack',

      // Masque le bandeau "DEBUG" en haut à droite.
      debugShowCheckedModeBanner: false,

      // Délégués et locales fournis par EasyLocalization.
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,

      // Thème Material 3 avec une couleur de base "teal".
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),

      // Écran de démarrage : écran de connexion.
      home: const LoginScreen(),
    );
  }
}