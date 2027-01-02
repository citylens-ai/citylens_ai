import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'crew_shift.dart';

/// Keeps the open shift on this phone, one for each account (SF-26). Nothing is
/// sent to Firestore. It stays after a sign-out, so two workers can share a
/// phone in the middle of their shifts.
class ShiftStore {
  const ShiftStore();

  static const String prefix = 'crew_shift_';

  /// The active shift of [userId], or null. Shifts that are over, of any
  /// account, are deleted here, and so are damaged values.
  Future<CrewShift?> load(String userId, DateTime now) async {
    CrewShift? found;
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys().toList()) {
        if (!key.startsWith(prefix)) continue;
        final saved = prefs.get(key);
        final shift = saved is String ? CrewShift.decode(saved) : null;
        if (shift == null || !shift.isActiveAt(now)) {
          await prefs.remove(key);
        } else if (key == '$prefix$userId') {
          found = shift;
        }
      }
    } catch (e) {
      debugPrint('The shift was not loaded: $e');
    }
    return found;
  }

  Future<void> save(String userId, CrewShift shift) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$prefix$userId', shift.encode());
    } catch (e) {
      debugPrint('The shift was not saved: $e');
    }
  }

  Future<void> delete(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('$prefix$userId');
    } catch (e) {
      debugPrint('The shift was not deleted: $e');
    }
  }
}
