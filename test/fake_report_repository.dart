import 'dart:async';

import 'package:citylens_ai/features/report/report_repository.dart';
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

  /// When set, the next write throws this error once.
  Object? failNextWrite;

  final StreamController<void> _changes = StreamController.broadcast();
  int _nextId = 0;
  final Map<String, Future<void>> _sending = {};

  @override
  ReportIds newIds() {
    final n = ++_nextId;
    return ReportIds(
      reportId: 'report$n',
      issueId: 'issue$n',
      photoId: 'photo$n',
    );
  }

  @override
  Future<void> submit(NewReport report) async {
    submitCalls++;
    final id = report.ids.reportId;
    final sending = _sending[id] ??= _write(report);
    try {
      await sending;
    } catch (_) {
      _sending.remove(id);
      rethrow;
    }
  }

  Future<void> _write(NewReport report) async {
    final docs = buildReportDocuments(report);
    await holdWrites?.future;
    if (reports.containsKey(docs.report.id)) return;
    final error = failNextWrite;
    if (error != null) {
      failNextWrite = null;
      throw error;
    }
    photos[docs.photo.id] = docs.photo;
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
