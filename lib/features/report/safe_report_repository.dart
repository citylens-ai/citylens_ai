import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart' show FirebaseException;
import 'package:flutter/foundation.dart';

import 'report.dart';
import '../../models/issue.dart';
import 'report_repository.dart';
import 'unsent_report_store.dart';

/// Neither the server, nor Firestore's queue, nor our own file has the report.
class ReportNotSavedException implements Exception {}

/// A [ReportRepository] that loses nothing when the app is closed while it
/// shows "Sending…".
///
/// It writes every report to the phone BEFORE [inner] starts to send it, and
/// deletes that copy only when the report is on the server or in Firestore's
/// own queue on the disk. What is left is sent by [sendUnsent] when the app
/// opens again. The ids stay the same, and the server accepts each id once,
/// so sending again never saves or counts a report twice.
class SafeReportRepository implements ReportRepository {
  SafeReportRepository(
    this.inner, {
    this.store = const UnsentReportStore(),
    this.clock = DateTime.now,
  });

  final ReportRepository inner;
  final UnsentReportStore store;
  final DateTime Function() clock;

  /// A report the server refuses is tried again at every start of the app,
  /// but not for ever. Without a refusal, a report is kept however old it is.
  static const Duration refusedLifetime = Duration(days: 14);

  /// Sends that are running now, by report id.
  final Map<String, Future<SubmitResult>> _running = {};

  /// Which report was kept (null), or discarded by the resident (its id).
  final StreamController<String?> _changes = StreamController.broadcast();

  @override
  ReportIds newIds({int extraPhotos = 0}) =>
      inner.newIds(extraPhotos: extraPhotos);

  @override
  Future<SubmitResult> submit(NewReport report) {
    buildReportDocuments(report); // never keep a report that is not valid
    return _once(report, () => _keep(report));
  }

  Future<SubmitResult> _once(
    NewReport report,
    Future<bool> Function() keep,
  ) async {
    final id = report.ids.reportId;
    final running = _running[id] ??= _send(report, keep);
    try {
      return await running;
    } finally {
      _running.remove(id);
    }
  }

  Future<SubmitResult> _send(
    NewReport report,
    Future<bool> Function() keep,
  ) async {
    final kept = await keep();
    final result = await inner.submit(report);
    if (result.isSafe) {
      await _forget(report.userId, report.ids.reportId);
    } else if (!kept) {
      throw ReportNotSavedException();
    }
    return result;
  }

  /// False when the phone could not save it, for example because it is full.
  /// Sending goes on: it is still the best chance for the report.
  Future<bool> _keep(NewReport report) async {
    try {
      await store.save(report, clock());
      _changes.add(null);
      return true;
    } catch (e) {
      debugPrint('Could not keep a copy of the report: $e');
      return false;
    }
  }

  Future<void> _forget(String userId, String reportId) async {
    try {
      await store.delete(userId, reportId);
    } catch (e) {
      // Sent again at the next start; the server already knows the id.
      debugPrint('Could not delete the copy of a sent report: $e');
    }
  }

  Future<List<UnsentReport>> _unsent(String userId) async {
    try {
      return await store.load(userId);
    } catch (e) {
      debugPrint('Could not read the unsent reports: $e');
      return const [];
    }
  }

  @override
  Future<void> sendUnsent(String userId) async {
    await inner.sendUnsent(userId);
    for (final (:report, :savedAt) in await _unsent(userId)) {
      try {
        await _once(report, () async => true);
      } on FirebaseException catch (e) {
        debugPrint('The server refused an unsent report: ${e.code}');
        if (clock().difference(savedAt) >= refusedLifetime) {
          await _forget(userId, report.ids.reportId);
        }
      } catch (e) {
        debugPrint('An unsent report still waits: $e');
      }
    }
  }

  @override
  Future<void> discard(String userId, ReportIds ids) async {
    await inner.discard(userId, ids);
    await _forget(userId, ids.reportId);
    _changes.add(ids.reportId);
  }

  /// Only for reports on the server, so nothing is kept here.
  @override
  Future<EditOutcome> edit(
    Report report, {
    required IssueType type,
    required String description,
  }) => inner.edit(report, type: type, description: description);

  /// The reports Firestore knows, and the ones that wait on this phone.
  @override
  Stream<List<Report>> watchMyReports(String userId) {
    late final StreamController<List<Report>> out;
    final subscriptions = <StreamSubscription<Object?>>[];
    final waiting = <String, Report>{};
    List<Report>? known;
    // Until the phone was read once, a short "no reports yet" would be wrong.
    var phoneRead = false;

    void emit() {
      final reports = known;
      if (reports == null || !phoneRead || out.isClosed) return;
      final ids = {for (final report in reports) report.id};
      out.add(
        newestFirst([
          ...reports,
          for (final report in waiting.values)
            if (!ids.contains(report.id)) report,
        ]),
      );
    }

    // Only adds. A report whose copy was just deleted stays in the list until
    // Firestore shows it, so it never disappears for a moment.
    Future<void> readWaiting() async {
      for (final unsent in await _unsent(userId)) {
        waiting[unsent.report.ids.reportId] = _waitingReport(unsent);
      }
      phoneRead = true;
      emit();
    }

    out = StreamController(
      onListen: () {
        subscriptions
          ..add(
            _changes.stream.listen((discarded) {
              waiting.remove(discarded);
              readWaiting();
            }),
          )
          ..add(
            inner.watchMyReports(userId).listen((reports) {
              known = reports;
              emit();
            }, onError: out.addError),
          );
        readWaiting();
      },
      onCancel: () => Future.wait([for (final s in subscriptions) s.cancel()]),
    );
    return out.stream;
  }

  Report _waitingReport(UnsentReport unsent) {
    final report = unsent.report;
    return Report(
      id: report.ids.reportId,
      userId: report.userId,
      issueId: report.ids.issueId,
      photoId: report.ids.photoId,
      type: report.type,
      description: report.description,
      createdAt: unsent.savedAt,
      lat: report.lat,
      lng: report.lng,
      extraPhotoIds: report.ids.extraPhotoIds,
      waitingToSend: true,
    );
  }
}
