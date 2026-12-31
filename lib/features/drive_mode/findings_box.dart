import 'dart:async';

import 'package:flutter/foundation.dart';

import '../report/classification.dart';
import '../report/classification_service.dart';
import '../report/report_repository.dart';
import 'drive_config.dart';
import 'drive_finding.dart';
import 'drive_store.dart';

/// What happened to the last photo the AI looked at.
enum LastCheck { found, noIssue, noAnswer }

/// The photos and findings of the drive, for S-3 and S-4 (FR-17, FR-18).
///
/// One for the whole app, so the findings still wait when the worker leaves
/// S-4, and in the [store] also when the app is closed (FR-87). They belong to
/// one account: after a sign-out or with another user everything is deleted,
/// and so is everything older than [keepPhotosFor].
class FindingsBox extends ChangeNotifier {
  FindingsBox({
    required this.classifier,
    required this.reports,
    required this.store,
    this.clock = DateTime.now,
    this.maxWaiting = maxWaitingPhotos,
  });

  final ClassificationService classifier;
  final ReportRepository reports;
  final DriveStore store;
  final DateTime Function() clock;
  final int maxWaiting;

  /// Asked without an answer this often: only the worker asks again.
  static const int _maxAttempts = 3;

  String? _owner;
  bool _ownerKnown = false;
  bool _saveFailed = false;

  /// The file work, one thing after another: a photo is never saved after it
  /// was deleted.
  Future<void> _disk = Future.value();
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

  /// Everything that is not reviewed yet.
  int get count => _findings.length + _waiting.length;

  /// A photo could not be saved on the phone (it is full, or an iPhone): it
  /// is lost when the app is closed.
  bool get saveFailed => _saveFailed;

  /// Completes when the kept photos were read and every change was written.
  Future<void> get ready => _disk;

  bool isSending(DriveFinding finding) => _sending.contains(finding.id);

  /// Call it after every sign-in and sign-out.
  void onUserChanged(String? uid) {
    if (_ownerKnown && uid == _owner) return;
    _ownerKnown = true;
    _owner = uid;
    _saveFailed = false;
    _waiting.clear();
    _findings.clear();
    _sending.clear();
    _quotaUsedUp = false;
    _skipped = 0;
    _last = null;
    notifyListeners();
    _onDisk(() => store.deleteOthers(uid));
    if (uid != null) _onDisk(() => _load(uid));
  }

  /// The photos that waited when the app was closed. The AI is not asked
  /// about them until the worker starts a drive or presses "check again".
  Future<void> _load(String uid) async {
    final kept = await store.load(uid);
    if (_disposed || uid != _owner) return;
    final known = {for (final p in _all) p.ids!.reportId};
    for (final (:photo, :finding) in kept) {
      photo.owner = uid;
      if (known.contains(photo.ids!.reportId)) continue;
      finding == null ? _waiting.add(photo) : _findings.add(finding);
    }
    notifyListeners();
    removeOld();
  }

  Iterable<DrivePhoto> get _all =>
      _waiting.followedBy(_findings.map((f) => f.photo));

  /// Deletes what waited longer than [keepPhotosFor] (FR-87).
  void removeOld() {
    final now = clock();
    bool isOld(DrivePhoto photo) =>
        now.difference(photo.takenAt) >= keepPhotosFor;
    final old = [
      for (final photo in _all)
        if (isOld(photo) && !_sending.contains(photo.ids!.reportId)) photo,
    ];
    if (old.isEmpty) return;
    _waiting.removeWhere(old.contains);
    _findings.removeWhere((f) => old.contains(f.photo));
    old.forEach(_forget);
    notifyListeners();
  }

  void _onDisk(Future<void> Function() work) {
    _disk = _disk.then((_) => work()).catchError((Object e) {
      debugPrint('The kept drive photos could not be changed: $e');
    });
  }

  void _keep(DrivePhoto photo, [DriveFinding? finding]) {
    final owner = photo.owner;
    if (owner == null) return;
    _onDisk(() async {
      // Signed out while it waited for its turn.
      if (owner != _owner) return;
      try {
        await store.save(owner, (photo: photo, finding: finding));
      } catch (_) {
        _saveFailed = true;
        if (!_disposed) notifyListeners();
        rethrow;
      }
    });
  }

  void _forget(DrivePhoto photo) {
    final owner = photo.owner;
    if (owner == null) return;
    _onDisk(() => store.delete(owner, photo.ids!.reportId));
  }

  /// Call it when a drive starts: asks the AI again about old photos, also
  /// after "no quota left".
  void onDriveStarted() {
    _skipped = 0;
    removeOld();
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
      _forget(oldest);
    }
    photo
      ..ids ??= reports.newIds()
      ..owner = _owner;
    _waiting.add(photo);
    // Before the AI looks at it, so nothing is lost if the app is closed.
    _keep(photo);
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
    removed.forEach(_forget);
    notifyListeners();
    return removed;
  }

  void restoreWaiting(List<DrivePhoto> photos) {
    final mine = photos.where((p) => p.owner == _owner).toList();
    _waiting.insertAll(0, mine);
    mine.forEach(_keep);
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
        final finding = DriveFinding(
          ids: photo.ids!,
          photo: photo,
          suggestion: answer,
        );
        _findings.add(finding);
        _keep(photo, finding);
        _last = LastCheck.found;
        return true;
      // Nothing keeps the photo from here on: it is deleted (FR-17).
      case ClassificationSuggestion() || NoIssueFound():
        _forget(photo);
        _last = LastCheck.noIssue;
        return true;
      case ClassificationUnavailable(:final reason):
        photo.attempts++;
        _quotaUsedUp = reason == UnavailableReason.quota;
        _last = LastCheck.noAnswer;
        return false;
    }
  }

  /// The worker changed the place, the type or the severity of a finding.
  void change(DriveFinding changed) {
    final index = _findings.indexWhere((f) => f.id == changed.id);
    if (index < 0 || isSending(changed)) return;
    _findings[index] = changed;
    _keep(changed.photo, changed);
    notifyListeners();
  }

  /// Rejected: the finding and its photo are deleted (FR-19).
  void reject(DriveFinding finding) {
    _findings.removeWhere((f) => f.id == finding.id);
    _forget(finding.photo);
    notifyListeners();
  }

  void undoReject(DriveFinding finding) {
    // "Undo" can still be on the screen after a sign-out.
    if (finding.photo.owner != _owner) return;
    if (_findings.any((f) => f.id == finding.id)) return;
    _findings.add(finding);
    _keep(finding.photo, finding);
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
          type: finding.type,
          severity: finding.severity,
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
      // The report is safe now. If the app is closed before this, approving
      // again saves the same documents, so there is still one report.
      _forget(finding.photo);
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
