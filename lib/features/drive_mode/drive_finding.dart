import 'dart:typed_data';

import 'package:latlong2/latlong.dart';

import '../../location/location_service.dart';
import '../../models/issue.dart';
import '../report/classification.dart';
import '../report/report_repository.dart';

/// A photo from drive mode, already blurred (FR-23). The original does not
/// exist any more.
class DrivePhoto {
  DrivePhoto({
    required this.jpeg,
    required this.takenAt,
    this.point,
    this.accuracyMeters,
    this.isAutomatic = false,
  });

  final Uint8List jpeg;
  final DateTime takenAt;

  /// Where the phone was, or null when it did not know.
  final LatLng? point;
  final double? accuracyMeters;

  /// Taken by the phone while driving (FR-15), not by a tap.
  final bool isAutomatic;

  /// Its name on the phone, and the documents it becomes when a finding in it
  /// is approved. Made once, so approving twice saves it only once.
  ReportIds? ids;

  /// Whose photo it is. Both are set by the FindingsBox.
  String? owner;

  /// How often the AI was asked about it without an answer.
  int attempts = 0;
}

/// A possible issue that the AI found in a drive-mode photo. It waits until a
/// worker approves it (it becomes the worker's report) or rejects it (FR-18).
class DriveFinding {
  const DriveFinding({
    required this.ids,
    required this.photo,
    required this.suggestion,
    this.chosenPoint,
    this.chosenType,
    this.chosenSeverity,
  });

  final ReportIds ids;
  final DrivePhoto photo;
  final ClassificationSuggestion suggestion;

  /// The place the worker chose on the map.
  final LatLng? chosenPoint;

  /// What the worker corrected (FR-18). Null: as the AI said.
  final IssueType? chosenType;
  final int? chosenSeverity;

  IssueType get type => chosenType ?? suggestion.type;
  int get severity => chosenSeverity ?? suggestion.severity;

  /// Whether it is no longer what the AI said.
  bool get isCorrected =>
      type != suggestion.type || severity != suggestion.severity;

  String get id => ids.reportId;

  LatLng? get point => chosenPoint ?? photo.point;

  /// The place is missing or too rough: merging depends on it (FR-9), so the
  /// worker has to choose it on the map.
  bool get needsPlace =>
      chosenPoint == null &&
      (photo.point == null ||
          (photo.accuracyMeters ?? double.infinity) >
              DeviceLocation.goodAccuracyMeters);

  /// Shown with "?" and first in the list (PRD section 11).
  bool get isUnsure => suggestion.level != SuggestionLevel.confident;

  DriveFinding withPoint(LatLng point) => DriveFinding(
    ids: ids,
    photo: photo,
    suggestion: suggestion,
    chosenPoint: point,
    chosenType: chosenType,
    chosenSeverity: chosenSeverity,
  );

  DriveFinding corrected({required IssueType type, required int severity}) =>
      DriveFinding(
        ids: ids,
        photo: photo,
        suggestion: suggestion,
        chosenPoint: chosenPoint,
        chosenType: type,
        chosenSeverity: severity,
      );
}
