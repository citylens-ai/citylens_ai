import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:latlong2/latlong.dart';

import 'classification.dart';
import 'classification_service.dart';
import 'report.dart';
import 'report_repository.dart';
import '../../location/location_service.dart';
import '../../media/image_ops.dart';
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
enum ReportError {
  cameraDenied,
  cameraFailed,
  galleryFailed,
  photoFailed,
  sendFailed,
}

/// One blurred photo of the draft. Never the original.
class DraftPhoto {
  const DraftPhoto(this.jpeg, {this.fromGallery = false});

  final Uint8List jpeg;
  final bool fromGallery;
}

/// Asks the resident whether the problem in an old photo is still there.
/// Null: the photo does not say when it was taken.
typedef OldPhotoQuestion = Future<bool> Function(DateTime? takenAt);

/// The logic of S-6 New report (SF-2): up to three photos (FR-73) -> blur -> AI + location in
/// parallel -> the resident checks -> send. Business logic outside of the
/// widget, so it is tested without a screen.
///
/// A ChangeNotifier: when something changes it calls notifyListeners(), and
/// the screen (a ListenableBuilder) rebuilds.
class NewReportController extends ChangeNotifier {
  NewReportController({
    required this.takePhotoFile,
    required this.pickPhotoFile,
    required this.isStillThere,
    required this.processor,
    required this.classifier,
    required this.location,
    required this.reports,
    required this.userId,
    required this.languageCode,
    this.classifyTimeout = const Duration(seconds: 12),
    this.clock = DateTime.now,
  }) {
    description.addListener(_onDescriptionChanged);
  }

  final ReportPhotoTaker takePhotoFile;
  final ReportPhotoPicker pickPhotoFile;
  final OldPhotoQuestion isStillThere;
  final DateTime Function() clock;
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

  /// A gallery photo older than this may show a problem that is gone.
  static const Duration oldPhotoAge = Duration(days: 7);

  /// Severity of an issue the AI did not classify (PRD 1.4, US-1).
  static const int defaultSeverity = 3;

  // ----- State. Read by the screen; changed only by the methods below. -----

  ReportStep get step => _step;
  ReportStep _step = ReportStep.start;

  ReportError? get error => _error;
  ReportError? _error;

  /// The photos of the report, the main one first. At most
  /// [Report.maxPhotos], from the camera, the gallery or both.
  List<DraftPhoto> get photos => List.unmodifiable(_photos);
  final List<DraftPhoto> _photos = [];

  /// The main photo: the only one the AI sees. Never the original.
  Uint8List? get photo => _photos.firstOrNull?.jpeg;

  /// True while one more photo is being blurred. The rest of the screen
  /// stays, unlike in [ReportStep.processing].
  bool get addingPhoto => _addingPhoto;
  bool _addingPhoto = false;

  /// Whether another photo can be added now.
  bool get canAddPhoto =>
      _step == ReportStep.ready &&
      !_addingPhoto &&
      _photos.length < Report.maxPhotos;

  /// True for the choice of the main photo and for removing one.
  bool get canChangePhotos => _step == ReportStep.ready && !_addingPhoto;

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

  /// True while [point] is only the place that a gallery photo gave.
  bool get pointFromPhoto => _pointFromPhoto;
  bool _pointFromPhoto = false;

  /// A gallery photo can be from anywhere: the resident has to confirm the
  /// place on the map before sending (FR-73).
  bool get mustConfirmPlace =>
      !_pointFromMap && _photos.any((photo) => photo.fromGallery);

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
  /// after the AI answered (or gave up). "Other" also needs a description,
  /// and a gallery photo a confirmed place.
  bool get canSend =>
      _step == ReportStep.ready &&
      _photos.isNotEmpty &&
      !_addingPhoto &&
      !_classifying &&
      _type != null &&
      !descriptionMissing &&
      _point != null &&
      !mustConfirmPlace;

  /// The AI saw no issue in the main photo, and the resident was not asked
  /// yet whether to send it anyway. The question comes once per AI answer and
  /// never blocks a report (FR-74).
  bool get shouldAskAboutNoIssue => switch (_outcome) {
    // An answer that made no sense says nothing about the photo.
    NoIssueFound(:final invalidAnswer) => !invalidAnswer && !_askedNoIssue,
    _ => false,
  };
  bool _askedNoIssue = false;

  void noIssueAsked() => _askedNoIssue = true;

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

  /// The description that the AI filled in, to know the resident's own text.
  String _aiText = '';

  /// True from the tap until the camera or the gallery closes, including the
  /// time a permission dialog or a question is shown. [step] does not change in that time.
  bool _cameraOpen = false;
  bool _disposed = false;

  // ----- Actions -----

  /// Camera -> blur and compress -> AI and location together. With a photo
  /// already there it takes the main photo again; the others stay.
  Future<void> takePhoto() => _addPhoto(_fromCamera, replaceMain: true);

  /// One more photo from the camera (FR-73).
  Future<void> addPhotoFromCamera() => _addPhoto(_fromCamera);

  /// One more photo from the gallery, or the first one (FR-73).
  Future<void> addPhotoFromGallery() => _addPhoto(_fromGallery);

  Future<PickedPhoto?> _fromCamera() async {
    try {
      final path = await takePhotoFile();
      return path == null ? null : PickedPhoto(path);
    } on CameraAccessDeniedException {
      _error = ReportError.cameraDenied;
    } catch (_) {
      _error = ReportError.cameraFailed;
    }
    return null;
  }

  Future<PickedPhoto?> _fromGallery() async {
    final PickedPhoto? picked;
    try {
      picked = await pickPhotoFile();
    } catch (_) {
      _error = ReportError.galleryFailed;
      return null;
    }
    if (picked == null || !_isOld(picked.takenAt)) return picked;
    if (!_disposed && await isStillThere(picked.takenAt)) return picked;
    // Not used, so nobody else deletes this copy.
    try {
      await File(picked.path).delete();
    } on FileSystemException catch (e) {
      debugPrint('Could not delete a gallery photo that was not used: $e');
    }
    return null;
  }

  /// Also true without a date, or with one from the future: a wrong clock
  /// says nothing about the age.
  bool _isOld(DateTime? takenAt) {
    if (takenAt == null) return true;
    final age = clock().difference(takenAt);
    return age > oldPhotoAge || age < const Duration(days: -1);
  }

  /// One tap opens the camera or the gallery at most once: a tap while one is
  /// already opening does nothing.
  Future<void> _addPhoto(
    Future<PickedPhoto?> Function() open, {
    bool replaceMain = false,
  }) async {
    if (_cameraOpen || _addingPhoto) return;
    if (_step == ReportStep.processing || _step == ReportStep.sending) return;
    final hadPhoto = _photos.isNotEmpty;
    final isMain = replaceMain || !hadPhoto;
    if (!isMain && _photos.length >= Report.maxPhotos) return;
    _error = null;
    final PickedPhoto? picked;
    _cameraOpen = true;
    try {
      picked = await open();
    } finally {
      // Always, also after an error, so the resident can try again.
      _cameraOpen = false;
    }
    if (picked == null) return _notify(); // nothing new: keep what there is

    if (isMain) {
      _step = ReportStep.processing;
    } else {
      _addingPhoto = true;
    }
    _notify();
    final Uint8List jpeg;
    try {
      jpeg = await processor.process(picked.path);
    } on PhotoProcessingException {
      _addingPhoto = false;
      _step = hadPhoto ? ReportStep.ready : ReportStep.start;
      return _fail(ReportError.photoFailed);
    }
    _addingPhoto = false;
    _step = ReportStep.ready;
    if (_disposed) return;

    _startNewDraft();
    final photo = DraftPhoto(jpeg, fromGallery: open == _fromGallery);
    final place = picked.point;
    if (!isMain) {
      _photos.add(photo);
      if (_point == null && place != null) _usePhotoPlace(place);
      return _notify();
    }
    if (hadPhoto) _photos.removeAt(0);
    _photos.insert(0, photo);
    description.clear();
    if (!_pointFromMap && place != null) _usePhotoPlace(place);
    await Future.wait([
      _classifyMain(),
      // A point the resident chose on the map stays.
      if (!_pointFromMap && place == null) locate(),
    ]);
  }

  /// Only where the map starts: see [mustConfirmPlace].
  void _usePhotoPlace(LatLng place) {
    _draftNumber++; // a device location that is still on its way is dropped
    _locating = false;
    _locationFailure = null;
    _point = place;
    _accuracyMeters = null;
    _pointFromPhoto = true;
  }

  /// Other photos are another draft, with new ids. The old draft has ids only
  /// if sending it failed, and then a copy waits on the phone.
  void _startNewDraft() {
    if (_ids case final replaced?) unawaited(reports.discard(userId, replaced));
    _ids = null;
  }

  /// Makes photo [index] the main one. The AI looks at it, because only the
  /// main photo is classified (FR-73). A text the resident wrote stays.
  Future<void> makeMain(int index) async {
    if (!canChangePhotos || index < 1 || index >= _photos.length) return;
    _startNewDraft();
    _photos.insert(0, _photos.removeAt(index));
    await _classifyMain();
  }

  /// Removes photo [index]. When it was the main one, the next photo takes
  /// its place; without any photo the screen starts again.
  Future<void> removePhoto(int index) async {
    if (!canChangePhotos || index < 0 || index >= _photos.length) return;
    _startNewDraft();
    _photos.removeAt(index);
    if (index > 0) return _notify();
    if (_photos.isNotEmpty) return _classifyMain();
    _photoNumber++; // an AI answer for it is not needed any more
    _classifying = false;
    _clearAnswer();
    description.clear();
    _step = ReportStep.start;
    _notify();
  }

  void _clearAnswer() {
    _error = null;
    _outcome = null;
    _askedNoIssue = false;
    _type = null;
    _severity = defaultSeverity;
    if (description.text == _aiText) description.clear();
    _aiText = '';
  }

  /// Sends the main photo to the AI, and nothing else.
  Future<void> _classifyMain() async {
    final number = ++_photoNumber;
    _clearAnswer();
    _classifying = true;
    _notify();
    await _classify(_photos.first.jpeg, number);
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
        _aiText = shortenDescription(s.descriptionFor(languageCode()));
        // The resident's own text wins (after a change of the main photo).
        if (description.text.trim().isEmpty) description.text = _aiText;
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
        _pointFromPhoto = false;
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
    _pointFromPhoto = false;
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

    final suggestion = this.suggestion;
    try {
      final extras = [
        for (final photo in _photos.skip(1)) await shrinkExtraPhoto(photo.jpeg),
      ];
      final ids = _ids ??= reports.newIds(extraPhotos: extras.length);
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
        jpeg: photo!,
        extraJpegs: extras,
      );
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
    _photos.clear();
    _addingPhoto = false;
    _classifying = false;
    _clearAnswer();
    description.clear();
    _locating = false;
    _point = null;
    _accuracyMeters = null;
    _pointFromMap = false;
    _pointFromPhoto = false;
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
