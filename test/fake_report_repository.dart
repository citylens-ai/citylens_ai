import 'dart:async';

import 'package:citylens_ai/features/report/report_repository.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/models/photo.dart';
import 'package:citylens_ai/features/report/report.dart';

import 'fake_issue_repository.dart';

/// In-memory [ReportRepository] for tests. Builds the same documents as the
/// Firestore repository and saves the issue into [issues].
class FakeReportRepository implements ReportRepository {
  FakeReportRepository({FakeIssueRepository? issues})
    : issues = issues ?? FakeIssueRepository();

  final FakeIssueRepository issues;
  final Map<String, Report> reports = {};
  final Map<String, Photo> photos = {};

  /// How many times [submit] was called (double-tap tests).
  int submitCalls = 0;

  /// How many reports were really written.
  int writes = 0;

  /// When set, every write waits for this (to test the "sending" state).
  Completer<void>? holdWrites;

  /// The answer of a successful send (SF-9: joined, already reported).
  SubmitResult result = const SubmitResult(SubmitOutcome.newIssue);

  /// When set, the next write throws this error once.
  Object? failNextWrite;

  final StreamController<void> _changes = StreamController.broadcast();
  int _nextId = 0;
  final Map<String, Future<void>> _sending = {};

  /// Like the real repository: without an answer it is saved on the device.
  static const Duration answerTimeout = Duration(seconds: 10);

  @override
  ReportIds newIds({int extraPhotos = 0}) {
    final n = ++_nextId;
    return ReportIds(
      reportId: 'report$n',
      issueId: 'issue$n',
      photoId: 'photo$n',
      extraPhotoIds: [for (var i = 1; i <= extraPhotos; i++) 'photo$n-$i'],
    );
  }

  /// Every call of [submit], in order.
  final List<NewReport> submitted = [];

  @override
  Future<SubmitResult> submit(NewReport report) async {
    submitted.add(report);
    submitCalls++;
    final id = report.ids.reportId;
    final sending = _sending[id] ??= _write(report);
    try {
      await sending.timeout(answerTimeout);
      return result;
    } on TimeoutException {
      return const SubmitResult(SubmitOutcome.savedOffline);
    } catch (_) {
      _sending.remove(id);
      rethrow;
    }
  }

  /// When set, the next [edit] fails with this error.
  Object? failNextEdit;

  @override
  Future<EditOutcome> edit(
    Report report, {
    required IssueType type,
    required String description,
  }) async {
    final error = failNextEdit;
    failNextEdit = null;
    if (error != null) throw error;
    final issue = await issues.watchIssue(report.issueId).first;
    if (issue == null || issue.status != IssueStatus.received) {
      return EditOutcome.locked;
    }
    if (type != reports[report.id]!.type) {
      if (!canChangeType(report, issue)) return EditOutcome.typeLocked;
      issues.setType(issue.id, type);
    }
    putReport(report.copyWith(type: type, description: description));
    return EditOutcome.saved;
  }

  /// What the app asked for, in order.
  final List<String> sendUnsentCalls = [];
  final List<ReportIds> discarded = [];

  @override
  Future<void> sendUnsent(String userId) async => sendUnsentCalls.add(userId);

  @override
  Future<void> discard(String userId, ReportIds ids) async =>
      discarded.add(ids);

  Future<void> _write(NewReport report) async {
    final docs = buildReportDocuments(report);
    await holdWrites?.future;
    if (reports.containsKey(docs.report.id)) return;
    final error = failNextWrite;
    if (error != null) {
      failNextWrite = null;
      throw error;
    }
    for (final photo in [docs.photo, ...docs.extraPhotos]) {
      photos[photo.id] = photo;
    }
    issues.put(docs.issue);
    reports[docs.report.id] = docs.report;
    writes++;
    _changes.add(null);
  }

  /// Adds a report directly (for S-7 tests), like one sent earlier.
  void putReport(Report report) {
    reports[report.id] = report;
    _changes.add(null);
  }

  /// When set, [watchMyReports] fails with this error (load error tests).
  Object? watchError;

  @override
  Stream<List<Report>> watchMyReports(String userId) async* {
    final error = watchError;
    if (error != null) throw error;
    List<Report> mine() =>
        newestFirst(reports.values.where((r) => r.userId == userId));
    yield mine();
    await for (final _ in _changes.stream) {
      yield mine();
    }
  }
}
