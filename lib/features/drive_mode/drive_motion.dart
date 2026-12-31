import 'package:latlong2/latlong.dart';

import '../../logic/geo.dart';
import 'drive_config.dart';

/// One position of the phone during a drive.
class GpsFix {
  const GpsFix({
    required this.point,
    required this.accuracyMeters,
    required this.time,
    this.speed,
  });

  final LatLng point;
  final double accuracyMeters;

  /// When it reached the app.
  final DateTime time;

  /// Metres per second, or null when the phone does not know it.
  final double? speed;
}

enum DriveMotion { noSignal, moving, standing }

/// Decides if the vehicle is standing, so a photo may be taken by hand
/// (FR-16). When in doubt it says "moving".
class MotionDetector {
  GpsFix? _last;
  DateTime? _slowSince;

  GpsFix? get last => _last;

  void add(GpsFix fix) {
    final speed = fix.speed ?? _speedBetween(_last, fix);
    final before = _last;
    // After a gap nobody knows what happened in between.
    if (before != null && fix.time.difference(before.time) >= signalLostAfter) {
      _slowSince = null;
    }
    _last = fix;
    if (speed != null && speed < standingSpeed) {
      _slowSince ??= fix.time;
    } else {
      _slowSince = null;
    }
  }

  DriveMotion at(DateTime now) {
    final last = _last;
    if (last == null || now.difference(last.time) >= signalLostAfter) {
      return DriveMotion.noSignal;
    }
    final since = _slowSince;
    return since != null && last.time.difference(since) >= standingTime
        ? DriveMotion.standing
        : DriveMotion.moving;
  }

  static double? _speedBetween(GpsFix? from, GpsFix to) {
    if (from == null) return null;
    final seconds = to.time.difference(from.time).inMilliseconds / 1000;
    if (seconds <= 0) return null;
    return haversineMeters(from.point, to.point) / seconds;
  }
}
