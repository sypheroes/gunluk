import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final AppSettings instance = AppSettings._();

  static const List<String> defaultReactions = <String>[
    '❤️',
    '😂',
    '😮',
    '😢',
    '😡',
    '👍',
  ];

  static const String _kFont = 'font_size';
  static const String _kLock = 'lock_enabled';
  static const String _kReactions = 'reactions';
  static const String _kReminder = 'reminder_enabled';
  static const String _kReminderH = 'reminder_hour';
  static const String _kReminderM = 'reminder_minute';

  SharedPreferences? _prefs;

  double fontSize = 16;
  bool lockEnabled = true;
  List<String> reactions = List<String>.of(defaultReactions);
  bool reminderEnabled = false;
  int reminderHour = 22;
  int reminderMinute = 0;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _prefs = p;
    fontSize = p.getDouble(_kFont) ?? 16;
    lockEnabled = p.getBool(_kLock) ?? true;
    final r = p.getStringList(_kReactions);
    if (r != null && r.length == 6) reactions = List<String>.of(r);
    reminderEnabled = p.getBool(_kReminder) ?? false;
    reminderHour = p.getInt(_kReminderH) ?? 22;
    reminderMinute = p.getInt(_kReminderM) ?? 0;
  }

  Future<void> setFontSize(double v, {bool persist = true}) async {
    fontSize = v;
    notifyListeners();
    if (persist) await _prefs?.setDouble(_kFont, v);
  }

  Future<void> setLockEnabled(bool v) async {
    lockEnabled = v;
    notifyListeners();
    await _prefs?.setBool(_kLock, v);
  }

  Future<void> setReaction(int slot, String emoji) async {
    final list = List<String>.of(reactions);
    list[slot] = emoji;
    reactions = list;
    notifyListeners();
    await _prefs?.setStringList(_kReactions, list);
  }

  Future<void> resetReactions() async {
    reactions = List<String>.of(defaultReactions);
    notifyListeners();
    await _prefs?.setStringList(_kReactions, reactions);
  }

  Future<void> setReminderEnabled(bool v) async {
    reminderEnabled = v;
    notifyListeners();
    await _prefs?.setBool(_kReminder, v);
  }

  Future<void> setReminderTime(int hour, int minute) async {
    reminderHour = hour;
    reminderMinute = minute;
    notifyListeners();
    await _prefs?.setInt(_kReminderH, hour);
    await _prefs?.setInt(_kReminderM, minute);
  }
}
