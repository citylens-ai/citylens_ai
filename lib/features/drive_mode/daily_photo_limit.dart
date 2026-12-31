import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'drive_config.dart';

/// Counts the drive photos of this phone today (R-2). Only the day and a
/// number are saved.
class DailyPhotoLimit {
  DailyPhotoLimit({this.max = maxPhotosPerDay, this.clock = DateTime.now});

  final int max;
  final DateTime Function() clock;

  static const _dayKey = 'drive_photos_day';
  static const _countKey = 'drive_photos_count';

  String? _day;
  int _count = 0;

  String get _today {
    final now = clock();
    return '${now.year}-${now.month}-${now.day}';
  }

  int get usedToday => _day == _today ? _count : 0;

  bool get isReached => usedToday >= max;

  /// What was counted before the app was closed.
  Future<void> load() async {
    if (_day != null) return;
    try {
      final saved = await SharedPreferences.getInstance();
      _day ??= saved.getString(_dayKey);
      _count = saved.getInt(_countKey) ?? 0;
    } catch (e) {
      debugPrint('Could not read the number of drive photos: $e');
    }
  }

  Future<void> countPhoto() async {
    _count = usedToday + 1;
    final day = _day = _today;
    final count = _count;
    try {
      final saved = await SharedPreferences.getInstance();
      await saved.setInt(_countKey, count);
      await saved.setString(_dayKey, day);
    } catch (e) {
      debugPrint('Could not save the number of drive photos: $e');
    }
  }
}
