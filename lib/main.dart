import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:meditrack/services/alarm.dart';
import 'package:meditrack/services/notification_service.dart';
import 'package:meditrack/presentation/providers/auth_provider.dart';
import 'package:meditrack/presentation/providers/medicament_provider.dart';
import 'package:meditrack/presentation/screens/auth/login_screen.dart';
import 'package:meditrack/services/missed_dose_alarm.dart';
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
    await AlarmService.init();
    await NotificationService.init();
    try {
      await MissedDoseAlarm.init();
    } catch (e) {
      debugPrint('Erreur init MissedDoseAlarm: $e');
    }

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
}

class MediTrackApp extends StatelessWidget {
  const MediTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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