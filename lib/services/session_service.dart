import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';

class SessionService {
  static const _kEmail = 'remembered_email';

  static Future<void> remember(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kEmail, email.trim());
  }

  static Future<String?> rememberedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    final v = prefs.getString(_kEmail);
    return (v == null || v.isEmpty) ? null : v;
  }

  static Future<void> forget() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kEmail);
  }
}