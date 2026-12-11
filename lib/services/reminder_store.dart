// Persistência dos lembretes (alertas de fases + lembretes do
// usuário) nas SharedPreferences, num único JSON.

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/reminder.dart';

class ReminderStore {
  static const String _key = 'reminder_data';

  Future<ReminderData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return ReminderData.empty;
    try {
      return ReminderData.fromJson(jsonDecode(raw));
    } catch (_) {
      return ReminderData.empty;
    }
  }

  Future<void> save(ReminderData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(data.toJson()));
  }
}
