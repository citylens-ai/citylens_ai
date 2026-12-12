import 'dart:async';
import 'dart:typed_data';

import 'package:citylens_ai/data/issue_repository.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/models/issue_closure.dart';
import 'package:citylens_ai/models/photo.dart';

/// In-memory [IssueRepository] for tests. No Firebase needed.
class FakeIssueRepository implements IssueRepository {
  final Map<String, Issue> _issues = {};
  final Map<String, Photo> _photos = {};
  final Map<String, IssueClosure> _closures = {};
  final StreamController<void> _changes = StreamController.broadcast();
  int _nextPhotoId = 0;

  /// All stored issues, by id.
  Map<String, Issue> get issues => Map.unmodifiable(_issues);

  /// All stored photos, by id.
  Map<String, Photo> get photos => Map.unmodifiable(_photos);

  /// All stored closures, by issue id.
  Map<String, IssueClosure> get closures => Map.unmodifiable(_closures);

  /// When set, [closeIssue] throws it (for example to test an error message).
  Object? closeError;

  /// When set, [closeIssue] completes only after this future (no network).
  Future<void>? closeWaitsFor;

  /// Adds or replaces an issue, as the server would.
  void put(Issue issue) {
    _issues[issue.id] = issue;
    _changes.add(null);
  }

  /// Adds or replaces a photo.
  void putPhoto(Photo photo) => _photos[photo.id] = photo;

  @override
  Future<Issue?> getIssue(String id) async => _issues[id];

  @override
  Stream<Issue?> watchIssue(String id) async* {
    yield _issues[id];
    await for (final _ in _changes.stream) {
      yield _issues[id];
    }
  }

  @override
  Future<Photo?> getPhoto(String photoId) async => _photos[photoId];

  @override
  String newPhotoId() => 'photo-${_nextPhotoId++}';

  @override
  Future<void> closeIssue({
    required String issueId,
    required String closedBy,
    required String afterPhotoId,
    required Uint8List jpeg,
  }) async {
    final error = closeError;
    if (error != null) throw error;
    // Like Firestore offline: the server answer comes later (or never).
    final wait = closeWaitsFor;
    if (wait != null) await wait;
    final issue = _issues[issueId];
    if (issue == null) throw StateError('No issue $issueId');
    final now = DateTime.now();
    _photos[afterPhotoId] = Photo(
      id: afterPhotoId,
      issueId: issueId,
      takenBy: closedBy,
      kind: PhotoKind.after,
      takenAt: now,
      jpeg: jpeg,
    );
    _closures[issueId] = IssueClosure(
      issueId: issueId,
      closedBy: closedBy,
      closedAt: now,
    );
    put(_closed(issue, now));
  }

  /// [issue] after the close transition (the same fields the real batch
  /// changes: status, closedAt, verificationResult).
  static Issue _closed(Issue issue, DateTime closedAt) => Issue(
    id: issue.id,
    type: issue.type,
    severity: issue.severity,
    status: IssueStatus.fixed,
    lat: issue.lat,
    lng: issue.lng,
    geohash: issue.geohash,
    priorityScore: issue.priorityScore,
    reportersCount: issue.reportersCount,
    createdAt: issue.createdAt,
    descriptionHe: issue.descriptionHe,
    descriptionAr: issue.descriptionAr,
    descriptionEn: issue.descriptionEn,
    isUrgent: issue.isUrgent,
    photoId: issue.photoId,
    classificationPending: issue.classificationPending,
    nearSensitivePlace: issue.nearSensitivePlace,
    rainTomorrow: issue.rainTomorrow,
    closedAt: closedAt,
    verificationResult: VerificationResults.notVerified,
    place: issue.place,
  );
}
