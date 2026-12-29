import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the time of the last use on this device. Nothing else: no account,
/// no email.
class LastUseStore {
  const LastUseStore();

  static const String key = 'session_last_use';

  /// Null when there is no saved time, or when it cannot be read.
  Future<DateTime?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final millis = prefs.getInt(key);
      return millis == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(millis);
    } catch (e) {
      debugPrint('Could not load the last use: $e');
      return null;
    }
  }

  Future<void> save(DateTime time) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(key, time.millisecondsSinceEpoch);
    } catch (e) {
      debugPrint('Could not save the last use: $e');
    }
  }

  Future<void> clear() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
    } catch (e) {
      debugPrint('Could not delete the last use: $e');
    }
  }
}
