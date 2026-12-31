import 'package:flutter/foundation.dart';

import '../report/classification.dart';
import '../report/classification_service.dart';
import '../report/report_repository.dart';
import 'drive_config.dart';
import 'drive_finding.dart';

/// What happened to the last photo the AI looked at.
enum LastCheck { found, noIssue, noAnswer }

/// The photos and findings of the drive, for S-3 and S-4 (FR-17, FR-18).
///
/// One for the whole app, so the findings still wait when the worker leaves
/// S-4. They belong to one account: with another user everything is deleted.
class FindingsBox extends ChangeNotifier {
  FindingsBox({
    required this.classifier,
    required this.reports,
    this.maxWaiting = maxWaitingPhotos,
  });

  final ClassificationService classifier;
  final ReportRepository reports;
  final int maxWaiting;

  /// Asked without an answer this often: only the worker asks again.
  static const int _maxAttempts = 3;

  String? _owner;
  final List<DrivePhoto> _waiting = [];
  final List<DriveFinding> _findings = [];
  final Set<String> _sending = {};
  DrivePhoto? _beingChecked;
  int _skipped = 0;
  bool _quotaUsedUp = false;
  bool _disposed = false;
  LastCheck? _last;

  /// Whose photos these are.
  String? get owner => _owner;

  /// Findings to review: the unsure ones first, then by time.
  List<DriveFinding> get findings => [
    ..._findings.where((f) => f.isUnsure),
    ..._findings.where((f) => !f.isUnsure),
  ];

  /// Photos without an answer of the AI, the one it looks at included.
  int get waitingCount => _waiting.length;
  bool get isFull => _waiting.length >= maxWaiting;

  /// The AI is looking at a photo now.
  bool get isChecking => _beingChecked != null;

  /// Automatic photos that were deleted without a check, because the AI was
  /// slower than the drive.
  int get skippedCount => _skipped;

  /// The AI refused because the free quota is used up. It is asked again only
  /// when the worker starts a drive or presses "check again".
  bool get quotaUsedUp => _quotaUsedUp;
  LastCheck? get last => _last;

  bool isSending(DriveFinding finding) => _sending.contains(finding.id);

  /// Call it after every sign-in and sign-out.
  void onUserChanged(String? uid) {
    if (uid == _owner) return;
    _owner = uid;
    _waiting.clear();
    _findings.clear();
    _sending.clear();
    _quotaUsedUp = false;
    _skipped = 0;
    _last = null;
    notifyListeners();
  }

  /// Call it when a drive starts: asks the AI again about old photos, also
  /// after "no quota left".
  void onDriveStarted() {
    _skipped = 0;
    checkAgain();
  }

  /// Gives a blurred photo to the AI, after the ones that wait already. When
  /// too many wait, the oldest automatic one is deleted; a photo that the
  /// worker took is never deleted for this.
  void add(DrivePhoto photo) {
    if (isFull && photo.isAutomatic) {
      _skipped++;
      final oldest = _waiting
          .where((p) => p.isAutomatic && p != _beingChecked)
          .firstOrNull;
      if (oldest == null) {
        notifyListeners();
        return;
      }
      _waiting.remove(oldest);
    }
    _waiting.add(photo);
    notifyListeners();
    _check();
  }

  /// Asks the AI again about the photos without an answer.
  void checkAgain() {
    for (final photo in _waiting) {
      photo.attempts = 0;
    }
    _quotaUsedUp = false;
    notifyListeners();
    _check();
  }

  /// Deletes the photos the AI did not check. Returns them, for "undo".
  List<DrivePhoto> removeWaiting() {
    final removed = List.of(_waiting);
    _waiting.clear();
    notifyListeners();
    return removed;
  }

  void restoreWaiting(List<DrivePhoto> photos) {
    _waiting.insertAll(0, photos);
    notifyListeners();
  }

  /// One photo after another. A photo without an answer waits for the next
  /// time, so it does not stop the others.
  Future<void> _check() async {
    if (_beingChecked != null || _quotaUsedUp) return;
    final failed = <DrivePhoto>{};
    try {
      while (!_disposed && !_quotaUsedUp) {
        final photo = _waiting
            .where((p) => p.attempts < _maxAttempts && !failed.contains(p))
            .firstOrNull;
        if (photo == null) break;
        _beingChecked = photo;
        final owner = _owner;
        final answer = await classifier.classify(photo.jpeg);
        // The user changed, or the worker deleted the photo.
        if (_disposed || owner != _owner || !_waiting.contains(photo)) continue;
        if (!_accept(photo, answer)) failed.add(photo);
        notifyListeners();
      }
    } finally {
      _beingChecked = null;
      if (!_disposed) notifyListeners();
    }
  }

  /// False when the AI gave no answer.
  bool _accept(DrivePhoto photo, ClassificationOutcome answer) {
    if (answer is! ClassificationUnavailable) _waiting.remove(photo);
    switch (answer) {
      case ClassificationSuggestion() when answer.confidence >= minConfidence:
        _findings.add(
          DriveFinding(ids: reports.newIds(), photo: photo, suggestion: answer),
        );
        _last = LastCheck.found;
        return true;
      // Nothing keeps the photo from here on: it is deleted (FR-17).
      case ClassificationSuggestion() || NoIssueFound():
        _last = LastCheck.noIssue;
        return true;
      case ClassificationUnavailable(:final reason):
        photo.attempts++;
        _quotaUsedUp = reason == UnavailableReason.quota;
        _last = LastCheck.noAnswer;
        return false;
    }
  }

  void setPlace(DriveFinding finding, DriveFinding moved) {
    final index = _findings.indexWhere((f) => f.id == finding.id);
    if (index < 0) return;
    _findings[index] = moved;
    notifyListeners();
  }

  /// Rejected: the finding and its photo are deleted (FR-19).
  void reject(DriveFinding finding) {
    _findings.removeWhere((f) => f.id == finding.id);
    notifyListeners();
  }

  void undoReject(DriveFinding finding) {
    if (_findings.any((f) => f.id == finding.id)) return;
    _findings.add(finding);
    notifyListeners();
  }

  /// Approved: it becomes the worker's own report, and joins an open issue of
  /// the same type up to 30 m away (FR-19, FR-9). Null when it is already
  /// being sent. After an error the finding still waits.
  Future<SubmitResult?> approve(
    DriveFinding finding, {
    required String languageCode,
  }) async {
    final owner = _owner;
    final point = finding.point;
    if (owner == null || point == null || finding.needsPlace) {
      throw StateError('This finding cannot be sent yet');
    }
    if (!_sending.add(finding.id)) return null;
    notifyListeners();
    final suggestion = finding.suggestion;
    try {
      final result = await reports.submit(
        NewReport(
          ids: finding.ids,
          userId: owner,
          type: suggestion.type,
          severity: suggestion.severity,
          lat: point.latitude,
          lng: point.longitude,
          description: suggestion.descriptionFor(languageCode),
          descriptionHe: suggestion.descriptionHe,
          descriptionAr: suggestion.descriptionAr,
          descriptionEn: suggestion.descriptionEn,
          classificationPending: false,
          jpeg: finding.photo.jpeg,
        ),
      );
      _findings.removeWhere((f) => f.id == finding.id);
      return result;
    } finally {
      _sending.remove(finding.id);
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
