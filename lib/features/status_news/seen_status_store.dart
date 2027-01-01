import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/issue.dart';

/// The last status that the resident was told about, for every issue of
/// theirs (SF-23, NFR-31). Only issue ids and statuses, on this phone only, one
/// list per account, deleted at the sign-out.
class SeenStatusStore {
  const SeenStatusStore();

  static const String _prefix = 'seen_status_';

  /// Null when nothing was ever saved for [userId]: the first use.
  Future<Map<String, IssueStatus>?> load(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('$_prefix$userId');
      if (saved == null) return null;
      return {
        for (final MapEntry(:key, :value)
            in (jsonDecode(saved) as Map<String, dynamic>).entries)
          key: ?IssueStatus.fromCode(value),
      };
    } catch (e) {
      // Like a first use: no messages about old changes.
      debugPrint('The seen statuses were not loaded: $e');
      return null;
    }
  }

  Future<void> save(String userId, Map<String, IssueStatus> seen) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '$_prefix$userId',
        jsonEncode({
          for (final MapEntry(:key, :value) in seen.entries) key: value.code,
        }),
      );
    } catch (e) {
      debugPrint('The seen statuses were not saved: $e');
    }
  }

  /// Deletes the lists of every account except [userId]. Null: of all.
  Future<void> deleteOthers(String? userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in prefs.getKeys()) {
        if (key.startsWith(_prefix) && key != '$_prefix$userId') {
          await prefs.remove(key);
        }
      }
    } catch (e) {
      debugPrint('Old seen statuses were not deleted: $e');
    }
  }
}
