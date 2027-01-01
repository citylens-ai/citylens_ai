import 'package:latlong2/latlong.dart';

import '../../logic/geo.dart';
import 'drive_config.dart';
import 'drive_motion.dart';

/// Measures how far the vehicle really went, to take a photo every
/// [metersPerPhoto] metres (FR-15). Standing in traffic, GPS jumps and rough
/// positions are not progress.
class DriveProgress {
  GpsFix? _last;

  /// From here the next step is measured.
  LatLng? _anchor;
  double _meters = 0;
  DateTime? _lastPhoto;

  /// A position too far away to be true, unless the next ones agree with it.
  GpsFix? _suspect;
  int _suspectCount = 0;

  /// Returns both ends of the step when the vehicle clearly moved on, and
  /// nothing for every position that is not progress. The coverage map (SF-15)
  /// uses only these places.
  List<LatLng> add(GpsFix fix) {
    if (fix.accuracyMeters > maxAccuracyMeters) return const [];
    final last = _last;
    if (last != null && _isJump(last, fix)) {
      final suspect = _suspect;
      _suspectCount = suspect != null && !_isJump(suspect, fix)
          ? _suspectCount + 1
          : 1;
      _suspect = fix;
      if (_suspectCount < 3) return const [];
      // Three in a row: the positions before were wrong. Measure from here,
      // without the distance of the jump.
      _anchor = null;
    }
    _suspect = null;
    _suspectCount = 0;
    _last = fix;
    final anchor = _anchor ??= fix.point;
    final step = haversineMeters(anchor, fix.point);
    // A standing phone "walks" a few metres around. Only a clear step counts.
    if (step >= minStepMeters && step >= fix.accuracyMeters) {
      _meters += step;
      _anchor = fix.point;
      return [anchor, fix.point];
    }
    return const [];
  }

  bool isDue(DateTime now) {
    final last = _lastPhoto;
    return _meters >= metersPerPhoto &&
        (last == null || now.difference(last) >= minTimeBetweenPhotos);
  }

  /// Fast driving can pass more than [metersPerPhoto] between two photos: that
  /// is one photo, not several.
  void photoTaken(DateTime now) {
    _meters %= metersPerPhoto;
    _lastPhoto = now;
  }

  /// After the app was not in front: where the vehicle went is unknown.
  void restart() {
    _last = null;
    _anchor = null;
    _suspect = null;
    _suspectCount = 0;
    _meters = 0;
  }

  static bool _isJump(GpsFix from, GpsFix to) {
    final seconds = to.time.difference(from.time).inMilliseconds / 1000;
    final meters = haversineMeters(from.point, to.point);
    return meters > jumpSpeed * (seconds < 1 ? 1 : seconds);
  }
}
