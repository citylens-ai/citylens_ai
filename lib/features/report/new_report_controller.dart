import 'dart:async';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';

import 'classification.dart';
import 'classification_service.dart';
import 'report.dart';
import 'report_repository.dart';
import '../../location/location_service.dart';
import '../../media/photo_processor.dart';
import 'report_photo.dart';
import '../../models/issue.dart';

/// Where the new report is (S-6). The steps go in this order; "retake"
/// starts again from [processing].
enum ReportStep {
  /// No photo yet.
  start,

  /// The photo is being blurred and compressed on the device (FR-23).
  processing,

  /// A photo exists: the resident checks type, description and location.
  /// (The AI and the location may still be working: see
  /// [NewReportController.classifying] and [NewReportController.locating].)
  ready,

  /// "Send report" was tapped and the write is running.
  sending,

  /// The server confirmed the report. [NewReportController.result] tells
  /// whether it joined an existing issue (SF-9).
  sent,

  /// No server answer in time: the report waits on the phone and is sent
  /// when the connection returns.
  savedOffline,
}

/// A message to show on S-6. Only one at a time.
enum ReportError { cameraDenied, cameraFailed, photoFailed, sendFailed }

/// The logic of S-6 New report (SF-2): photo -> blur -> AI + location in
/// parallel -> the resident checks -> send. Business logic outside of the
/// widget, so it is tested without a screen.
///
/// A ChangeNotifier: when something changes it calls notifyListeners(), and
/// the screen (a ListenableBuilder) rebuilds.
class NewReportController extends ChangeNotifier {
  NewReportController({
    required this.takePhotoFile,
    required this.processor,
    required this.classifier,
    required this.location,
    required this.reports,
    required this.userId,
    required this.languageCode,
    this.classifyTimeout = const Duration(seconds: 12),
  }) {
    description.addListener(_onDescriptionChanged);
  }

  final ReportPhotoTaker takePhotoFile;
  final PhotoProcessor processor;
  final ClassificationService classifier;
  final LocationService location;
  final ReportRepository reports;
  final String userId;

  /// The app language now ('he', 'ar' or 'en'), for the AI description.
  final String Function() languageCode;

  /// A safety net only: the classifier itself gives up after 10 seconds
  /// (PRD section 11), so normally it answers first.
  final Duration classifyTimeout;

  /// Severity of an issue the AI did not classify (PRD 1.4, US-1).
  static const int defaultSeverity = 3;

  // ----- State. Read by the screen; changed only by the methods below. -----

  ReportStep get step => _step;
  ReportStep _step = ReportStep.start;

  ReportError? get error => _error;
  ReportError? _error;

  /// The blurred, compressed photo. Never the original.
  Uint8List? get photo => _photo;
  Uint8List? _photo;

  /// True while the AI works on the photo.
  bool get classifying => _classifying;
  bool _classifying = false;

  /// The AI result, null until it answered.
  ClassificationOutcome? get outcome => _outcome;
  ClassificationOutcome? _outcome;

  /// The chosen type: the AI's when it was sure enough, else the resident's.
  IssueType? get type => _type;
  IssueType? _type;

  /// The AI's, or without an AI severity the default or the resident's choice.
  int get severity => _severity;
  int _severity = defaultSeverity;

  /// The resident's description (prefilled with the AI's, max 120).
  final TextEditingController description = TextEditingController();

  /// True when the type is "other" and there is no description yet.
  bool get descriptionMissing =>
      Report.lacksDescription(_type, description.text);
  bool _descriptionWasMissing = false;

  /// Typing rebuilds the screen only when it changes what can be sent.
  void _onDescriptionChanged() {
    if (descriptionMissing != _descriptionWasMissing) _notify();
  }

  bool get locating => _locating;
  bool _locating = false;

  /// Where the issue is, null until known.
  LatLng? get point => _point;
  LatLng? _point;

  /// Accuracy of a device location in metres; null when chosen on the map.
  double? get accuracyMeters => _accuracyMeters;
  double? _accuracyMeters;

  /// True when the resident chose the point on the map (FR-6).
  bool get pointFromMap => _pointFromMap;
  bool _pointFromMap = false;

  /// Why there is no device location, null when there is no problem.
  LocationFailure? get locationFailure => _locationFailure;
  LocationFailure? _locationFailure;

  /// True when the issue will be saved as "ממתין לסיווג".
  bool get classificationPending => _outcome?.classificationPending ?? false;

  /// The AI suggestion, when the AI classified the photo.
  ClassificationSuggestion? get suggestion => switch (_outcome) {
    final ClassificationSuggestion s => s,
    _ => null,
  };

  /// True when the device location is less accurate than 50 m.
  bool get lowAccuracy {
    final accuracy = _accuracyMeters;
    return !_pointFromMap &&
        accuracy != null &&
        !DeviceLocation(_point!, accuracyMeters: accuracy).isAccurate;
  }

  /// "Send report" is enabled only with a photo, a type and a location,
  /// after the AI answered (or gave up). "Other" also needs a description.
  bool get canSend =>
      _step == ReportStep.ready &&
      _photo != null &&
      !_classifying &&
      _type != null &&
      !descriptionMissing &&
      _point != null;

  /// How the report was saved, null until it was.
  SubmitResult? get result => _result;
  SubmitResult? _result;

  /// The ids of this draft: created at the first "Send", kept for retries
  /// and double taps, so only one report is saved.
  ReportIds? _ids;

  /// Counts photos, so a late answer about an older photo is ignored.
  int _photoNumber = 0;

  /// Counts [reset] calls, so a late location for an old draft is ignored.
  int _draftNumber = 0;

  /// True from the tap until the camera closes, including the time the
  /// permission dialog is shown. [step] does not change in that time.
  bool _cameraOpen = false;
  bool _disposed = false;

  // ----- Actions -----

  /// Camera -> blur and compress -> AI and location together.
  /// One tap opens the camera at most once: a tap while it is already
  /// opening does nothing.
  Future<void> takePhoto() async {
    if (_cameraOpen) return;
    if (_step == ReportStep.processing || _step == ReportStep.sending) return;
    _error = null;
    final String? path;
    _cameraOpen = true;
    try {
      path = await takePhotoFile();
    } on CameraAccessDeniedException {
      return _fail(ReportError.cameraDenied);
    } catch (_) {
      return _fail(ReportError.cameraFailed);
    } finally {
      // Always, also after an error, so the resident can try again.
      _cameraOpen = false;
    }
    if (path == null) return _notify(); // closed the camera: keep the old one

    final hadPhoto = _photo != null;
    _step = ReportStep.processing;
    _notify();
    final Uint8List jpeg;
    try {
      jpeg = await processor.process(path);
    } on PhotoProcessingException {
      _step = hadPhoto ? ReportStep.ready : ReportStep.start;
      return _fail(ReportError.photoFailed);
    }

    // A new photo is a new draft: new AI answer, new ids. The old draft has
    // ids only if sending it failed, and then a copy waits on the phone.
    final number = ++_photoNumber;
    if (_ids case final replaced?) unawaited(reports.discard(userId, replaced));
    _ids = null;
    _photo = jpeg;
    _outcome = null;
    _type = null;
    _severity = defaultSeverity;
    description.clear();
    _classifying = true;
    _step = ReportStep.ready;
    _notify();

    await Future.wait([
      _classify(jpeg, number),
      // A point the resident chose on the map stays.
      if (!_pointFromMap) locate(),
    ]);
  }

  Future<void> _classify(Uint8List jpeg, int number) async {
    final outcome = await classifier
        .classify(jpeg)
        .timeout(
          classifyTimeout,
          onTimeout: () =>
              const ClassificationUnavailable(UnavailableReason.timeout),
        );
    if (number != _photoNumber) return; // an older photo: ignore
    _outcome = outcome;
    _classifying = false;
    switch (outcome) {
      case ClassificationSuggestion(
        level: SuggestionLevel.manual,
        :final severity,
      ):
        // Below 0.5: the resident chooses; the AI's severity stays.
        _severity = severity;
      case final ClassificationSuggestion s:
        _type = s.type;
        _severity = s.severity;
        description.text = shortenDescription(s.descriptionFor(languageCode()));
      case NoIssueFound() || ClassificationUnavailable():
        _severity = defaultSeverity;
    }
    _notify();
  }

  /// Reads the device location (again). On failure the resident marks the
  /// point on the map.
  Future<void> locate() async {
    final draft = _draftNumber;
    _locating = true;
    _locationFailure = null;
    _notify();
    try {
      final found = await location.currentLocation();
      if (draft != _draftNumber) return;
      if (!_pointFromMap) {
        _point = found.point;
        _accuracyMeters = found.accuracyMeters;
      }
    } on LocationException catch (e) {
      if (draft != _draftNumber) return;
      if (!_pointFromMap) _locationFailure = e.failure;
    }
    _locating = false;
    _notify();
  }

  /// The point chosen on the map (FR-6). Wins over the device location.
  void setPointFromMap(LatLng point) {
    _point = point;
    _pointFromMap = true;
    _accuracyMeters = null;
    _locationFailure = null;
    _notify();
  }

  void setType(IssueType type) {
    if (_classifying || _step != ReportStep.ready) return;
    _type = type;
    _notify();
  }

  /// The resident may choose the severity only when there is none from the AI
  /// (US-1). No AI answer can come later and replace it: [_classify] sets the
  /// outcome once per photo, and an answer after the time limit is dropped.
  bool get canChooseSeverity =>
      _step == ReportStep.ready && !_classifying && classificationPending;

  void setSeverity(int severity) {
    if (!canChooseSeverity || severity < 1 || severity > 5) return;
    _severity = severity;
    _notify();
  }

  /// Sends the report once. A second tap while sending does nothing.
  Future<void> submit() async {
    if (!canSend) return;
    _step = ReportStep.sending;
    _error = null;
    _notify();

    final ids = _ids ??= reports.newIds();
    final suggestion = this.suggestion;
    final report = NewReport(
      ids: ids,
      userId: userId,
      type: _type!,
      severity: _severity,
      lat: _point!.latitude,
      lng: _point!.longitude,
      description: shortenDescription(description.text.trim()),
      // The issue gets only the AI's texts, never the resident's (residents
      // can read issues, FR-33). Without an AI answer: empty.
      descriptionHe: suggestion?.descriptionHe ?? '',
      descriptionAr: suggestion?.descriptionAr ?? '',
      descriptionEn: suggestion?.descriptionEn,
      classificationPending: classificationPending,
      jpeg: _photo!,
    );
    try {
      final result = await reports.submit(report);
      _result = result;
      _step = result.outcome == SubmitOutcome.savedOffline
          ? ReportStep.savedOffline
          : ReportStep.sent;
    } catch (_) {
      _step = ReportStep.ready;
      _error = ReportError.sendFailed;
    }
    _notify();
  }

  /// A new, empty report (after "sent").
  void reset() {
    _photoNumber++;
    _draftNumber++;
    _step = ReportStep.start;
    _error = null;
    _photo = null;
    _classifying = false;
    _outcome = null;
    _type = null;
    _severity = defaultSeverity;
    description.clear();
    _locating = false;
    _point = null;
    _accuracyMeters = null;
    _pointFromMap = false;
    _locationFailure = null;
    _ids = null;
    _result = null;
    _notify();
  }

  void _fail(ReportError error) {
    _error = error;
    _notify();
  }

  /// notifyListeners, unless the screen is already gone.
  void _notify() {
    if (_disposed) return;
    _descriptionWasMissing = descriptionMissing;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    description.dispose();
    super.dispose();
  }
}
