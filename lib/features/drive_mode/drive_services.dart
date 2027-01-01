import '../../media/photo_processor.dart';
import '../coverage/coverage_repository.dart';
import 'daily_photo_limit.dart';
import 'drive_camera.dart';
import 'drive_positions.dart';
import 'findings_box.dart';

/// What drive mode needs from outside (SF-12). It exists only when the build
/// has the flag (see drive_config.dart); without it S-3 and S-4 are closed.
class DriveServices {
  const DriveServices({
    required this.newCamera,
    required this.positions,
    required this.photoProcessor,
    required this.dailyLimit,
    required this.findings,
    this.coverage,
    this.keepScreenOn = _nothing,
    this.clock = DateTime.now,
  });

  final DriveCamera Function() newCamera;
  final DrivePositions positions;

  /// Blurs on a larger image than the one it returns.
  final PhotoProcessor photoProcessor;
  final DailyPhotoLimit dailyLimit;
  final FindingsBox findings;

  /// Where the areas that were scanned are saved (SF-15). Null: nowhere.
  final CoverageRepository? coverage;
  final DateTime Function() clock;

  /// The screen stays on only during a drive (R-4).
  final Future<void> Function(bool on) keepScreenOn;

  static Future<void> _nothing(bool on) async {}
}
