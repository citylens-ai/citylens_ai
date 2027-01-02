import 'dart:async';
import 'dart:typed_data';

import 'package:citylens_ai/data/issue_repository.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/features/close_task/issue_closure.dart';
import 'package:citylens_ai/features/close_task/repair_check.dart';
import 'package:citylens_ai/features/close_task/resident_texts.dart';
import 'package:citylens_ai/models/photo.dart';

/// In-memory [IssueRepository] for tests. No Firebase needed.
class FakeIssueRepository implements IssueRepository {
  final Map<String, Issue> _issues = {};
  final Map<String, Photo> _photos = {};
  final Map<String, IssueClosure> _closures = {};
  final StreamController<void> _changes = StreamController.broadcast();

  /// All stored issues, by id.
  Map<String, Issue> get issues => Map.unmodifiable(_issues);

  /// All stored photos, by id.
  Map<String, Photo> get photos => Map.unmodifiable(_photos);

  /// All stored closures, by issue id.
  Map<String, IssueClosure> get closures => Map.unmodifiable(_closures);

  /// When set, the live streams of issues fail with it.
  Object? watchError;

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

  /// The resident corrected the type of the only report (SF-19).
  void setType(String id, IssueType type) =>
      put(_copy(_issues[id]!, type: type));

  /// Makes [photoId] the main photo, as if its report opened the issue.
  void setPhoto(String id, String photoId) =>
      put(_copy(_issues[id]!, photoId: photoId));

  /// The manager closed it without a repair (SF-8).
  void closeWithoutRepair(String id) => put(
    _copy(
      _issues[id]!,
      status: IssueStatus.fixed,
      closedAt: DateTime.now(),
      noRepair: true,
    ),
  );

  /// Another resident reported the issue.
  void countOneMore(String id) =>
      put(_copy(_issues[id]!, reportersCount: _issues[id]!.reportersCount + 1));

  /// When set, [getPhoto] throws it (for example permission denied).
  Object? photoError;

  @override
  Future<Issue?> getIssue(String id) async => _issues[id];

  @override
  Stream<Issue?> watchIssue(String id) async* {
    if (watchError case final error?) throw error;
    yield _issues[id];
    await for (final _ in _changes.stream) {
      yield _issues[id];
    }
  }

  @override
  Future<Photo?> getPhoto(String photoId) async {
    photoReads.add(photoId);
    if (photoError case final error?) throw error;
    return _photos[photoId];
  }

  /// Every photo id that was read, in order.
  final List<String> photoReads = [];

  /// The answer of [getIssueReports], for every issue.
  List<IssueReport> residentTexts = [];

  /// When set, [getIssueReports] throws it.
  Object? residentTextsError;

  /// When set, [getIssueReports] answers only after this (slow network).
  Future<void>? residentTextsWaitFor;

  /// The issues [getIssueReports] was asked for.
  final List<String> residentTextReads = [];

  @override
  Future<List<IssueReport>> getIssueReports(String issueId) async {
    residentTextReads.add(issueId);
    await residentTextsWaitFor;
    if (residentTextsError case final error?) throw error;
    return residentTexts;
  }

  @override
  String afterPhotoId(String issueId) => '$issueId-after';

  @override
  Future<void> closeIssue({
    required String issueId,
    required String closedBy,
    required String afterPhotoId,
    required Uint8List jpeg,
    RepairCheck? check,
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
      check: check,
    );
    // The same fields the real batch changes.
    put(
      _copy(
        issue,
        status: IssueStatus.fixed,
        closedAt: now,
        verificationResult: VerificationResults.notVerified,
      ),
    );
  }

  /// When set, [getRepairCheck] throws it.
  Object? repairCheckError;

  @override
  Future<RepairCheck?> getRepairCheck(String issueId) async {
    if (repairCheckError case final error?) throw error;
    return _closures[issueId]?.check;
  }

  @override
  Stream<List<Issue>> watchIssues() async* {
    if (watchError case final error?) throw error;
    yield _issues.values.toList();
    await for (final _ in _changes.stream) {
      yield _issues.values.toList();
    }
  }

  /// When set, [setUrgent] throws it (for example permission denied).
  Object? urgentError;

  @override
  Future<void> setUrgent(String issueId, {required bool urgent}) async {
    final error = urgentError;
    if (error != null) throw error;
    final issue = _issues[issueId];
    if (issue == null) throw StateError('No issue $issueId');
    put(_copy(issue, isUrgent: urgent));
    await updateWaitsFor;
  }

  /// When set, [setPlanned] throws it.
  Object? plannedError;

  /// When set, [setUrgent] and [setPlanned] complete only after this future,
  /// but the change shows at once (Firestore without a connection).
  Future<void>? updateWaitsFor;

  /// How many times [setPlanned] was called.
  int plannedCalls = 0;

  @override
  Future<void> setPlanned(String issueId, {required bool planned}) async {
    plannedCalls++;
    final error = plannedError;
    if (error != null) throw error;
    final issue = _issues[issueId];
    if (issue == null) throw StateError('No issue $issueId');
    // Like the security rules.
    if (issue.status == IssueStatus.fixed) {
      throw StateError('permission-denied');
    }
    put(
      _copy(
        issue,
        status: planned ? IssueStatus.planned : IssueStatus.received,
      ),
    );
    await updateWaitsFor;
  }

  /// [issue] with the given fields changed (Issue has no copyWith).
  static Issue _copy(
    Issue issue, {
    IssueType? type,
    String? photoId,
    IssueStatus? status,
    bool? isUrgent,
    DateTime? closedAt,
    String? verificationResult,
    int? reportersCount,
    bool? noRepair,
  }) => Issue(
    id: issue.id,
    type: type ?? issue.type,
    severity: issue.severity,
    status: status ?? issue.status,
    lat: issue.lat,
    lng: issue.lng,
    geohash: issue.geohash,
    priorityScore: issue.priorityScore,
    reportersCount: reportersCount ?? issue.reportersCount,
    createdAt: issue.createdAt,
    descriptionHe: issue.descriptionHe,
    descriptionAr: issue.descriptionAr,
    descriptionEn: issue.descriptionEn,
    isUrgent: isUrgent ?? issue.isUrgent,
    photoId: photoId ?? issue.photoId,
    classificationPending: issue.classificationPending,
    nearSensitivePlace: issue.nearSensitivePlace,
    rainTomorrow: issue.rainTomorrow,
    closedAt: closedAt ?? issue.closedAt,
    verificationResult: verificationResult ?? issue.verificationResult,
    noRepair: noRepair ?? issue.noRepair,
    place: issue.place,
  );

  /// When set, [watchFixedSince] fails with it.
  Object? fixedError;

  @override
  Stream<List<Issue>> watchFixedSince(DateTime start) async* {
    if (fixedError case final error?) throw error;
    List<Issue> fixed() => [
      for (final issue in _issues.values)
        if (issue.closedAt case final at? when !at.isBefore(start)) issue,
    ];
    yield fixed();
    await for (final _ in _changes.stream) {
      yield fixed();
    }
  }

  /// True: the phone has no connection (SF-26).
  bool get offline => _offline;
  bool _offline = false;
  set offline(bool value) {
    _offline = value;
    _changes.add(null);
  }

  @override
  Stream<bool> watchOpenIssuesFromPhone() async* {
    yield _offline;
    await for (final _ in _changes.stream) {
      yield _offline;
    }
  }

  // SF-4: the same filter as the Firestore query.
  @override
  Stream<List<Issue>> watchOpenIssues() async* {
    if (watchError case final error?) throw error;
    List<Issue> open() => [
      for (final issue in _issues.values)
        if (issue.status != IssueStatus.fixed) issue,
    ];
    yield open();
    await for (final _ in _changes.stream) {
      yield open();
    }
  }
}
