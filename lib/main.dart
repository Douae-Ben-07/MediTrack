import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:meditrack/services/alarm.dart';
import 'package:meditrack/services/dose_watcher.dart';
import 'package:meditrack/services/missed_dose_alarm.dart';
import 'package:meditrack/services/notification_service.dart';
import 'package:meditrack/services/tts_service.dart';
import 'package:meditrack/presentation/providers/auth_provider.dart';
import 'package:meditrack/presentation/providers/medicament_provider.dart';
import 'package:meditrack/presentation/screens/auth/login_screen.dart';
import 'package:meditrack/presentation/screens/auth/register_screen.dart'
    show AuthStore;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  try {
    await AuthStore.instance.init();
  } catch (e) {
    debugPrint('Erreur AuthStore.init: $e');
  }

  try {
    await TtsService.instance.init();
  } catch (e) {
    debugPrint('Erreur TtsService.init: $e');
  }

  await _initServices();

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
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => MedicamentProvider()),
        ],
        child: const MediTrackApp(),
      ),
    ),
  );

  try {
    DoseWatcher.start();
  } catch (e) {
    debugPrint('Erreur DoseWatcher.start: $e');
  }
}

Future<void> _initServices() async {
  try {
    final ok = await MissedDoseAlarm.demanderPermissionSms();
    debugPrint('[MediTrack] Permission SMS: $ok');
  } catch (e) {
    debugPrint('Erreur permission SMS: $e');
  }

  try {
    await AlarmService.init();
  } catch (e) {
    debugPrint('Erreur init AlarmService: $e');
  }

  try {
    await NotificationService.init(force: true);
  } catch (e) {
    debugPrint('Erreur init NotificationService: $e');
  }

  try {
    await MissedDoseAlarm.init();
  } catch (e) {
    debugPrint('Erreur init MissedDoseAlarm: $e');
  }
}

class MediTrackApp extends StatelessWidget {
  const MediTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: NotificationService.navigatorKey,
      title: 'MediTrack',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: const LoginScreen(),
    );
  }
}