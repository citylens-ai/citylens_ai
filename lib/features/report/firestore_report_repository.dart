import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../firebase/default_firebase.dart';
import 'report.dart';
import '../../data/firestore_mappers.dart';
import '../../models/issue.dart';
import 'geohash.dart';
import 'issue_matching.dart';
import 'report_repository.dart';

/// Points where a test can hold a save, to force two saves to meet or an
/// answer to come late. The app never sets them.
@visibleForTesting
class SaveHooks {
  const SaveHooks({
    this.beforeCommit,
    this.afterCommit,
    this.withoutGuards = false,
  });

  /// After the reads of an attempt (counted from 1), before its writes.
  final Future<void> Function(int attempt)? beforeCommit;

  /// The transaction is on the server, the app does not know it yet.
  final Future<void> Function()? afterCommit;

  /// The control of the race test: shows that the guards are needed.
  final bool withoutGuards;
}

typedef _SetDocument = void Function(
  DocumentReference<Map<String, dynamic>>,
  Map<String, Object?>,
);

/// The transaction of one save, also after the app stopped waiting for it.
class _Merge {
  int attempts = 0;
  bool abandoned = false;
}

class _AbandonedException implements Exception {}

/// The resident signed out while the report was being sent.
class SignedOutException implements Exception {}

/// [ReportRepository] on Cloud Firestore.
///
/// Online, a report is saved in ONE transaction that also looks for an open
/// issue to join (SF-9). Without a server answer it is saved like in
/// Sprint 01: one batch that waits on the device and opens a new issue. Both
/// ways use the same document ids, so only one of them can ever succeed.
class FirestoreReportRepository implements ReportRepository {
  FirestoreReportRepository([
    this._firestore,
    this.answerTimeout = const Duration(seconds: 10),
    @visibleForTesting this.hooks = const SaveHooks(),
  ]);

  final FirebaseFirestore? _firestore;

  /// How long the resident waits for the server.
  final Duration answerTimeout;
  final SaveHooks hooks;

  /// Who is signed in now. A report is sent only in the name of its own
  /// resident: after a sign-out Firestore would put it into the queue of the
  /// next account, where the server refuses it. Null: not checked (tests).
  String? Function()? currentUserId;

  /// Attempts of the transaction in total. Fewer than the 5 of the library,
  /// because each one may send the photo again (NFR-4).
  static const int maxAttempts = 3;

  /// Created on first use (`late`), so the app can create this repository
  /// in tests that never send a report, without Firebase.
  late final FirebaseFirestore _db = _firestore ?? defaultFirestore();

  /// Sends that are running or done, by report id. A second call with the
  /// same ids gets the same Future instead of a second write.
  final Map<String, Future<SubmitResult>> _sending = {};

  DocumentReference<Map<String, dynamic>> _issue(String id) =>
      _db.collection(Collections.issues).doc(id);

  DocumentReference<Map<String, dynamic>> _report(String id) =>
      _db.collection(Collections.reports).doc(id);

  DocumentReference<Map<String, dynamic>> _reporter(
    String issueId,
    String userId,
  ) => _issue(issueId).collection(Collections.reporters).doc(userId);

  @override
  ReportIds newIds({int extraPhotos = 0}) => ReportIds(
    // doc() without a path creates a random id on the device. Nothing is
    // written yet.
    reportId: _db.collection(Collections.reports).doc().id,
    issueId: _db.collection(Collections.issues).doc().id,
    photoId: _db.collection(Collections.photos).doc().id,
    extraPhotoIds: [
      for (var i = 0; i < extraPhotos; i++)
        _db.collection(Collections.photos).doc().id,
    ],
  );

  @override
  Future<SubmitResult> submit(NewReport report) async {
    final id = report.ids.reportId;
    final sending = _sending[id] ??= _save(report);
    try {
      final result = await sending;
      if (!result.isSafe) _sending.remove(id); // may be sent again
      return result;
    } catch (_) {
      _sending.remove(id); // allow a retry after a failure
      rethrow;
    }
  }

  /// Firestore sends its own queue by itself.
  @override
  Future<void> sendUnsent(String userId) async {}

  @override
  Future<void> discard(String userId, ReportIds ids) async {}

  bool _isSignedOut(ReportDocuments docs) {
    final current = currentUserId;
    return current != null && current() != docs.report.userId;
  }

  Future<SubmitResult> _save(NewReport report) async {
    final docs = buildReportDocuments(report);
    final clock = Stopwatch()..start();
    final merge = _Merge();
    final answer = _mergeOrCreate(docs, merge);
    try {
      return await answer.timeout(answerTimeout);
    } on TimeoutException {
      // No new attempt from now on. One that was already sent can still
      // succeed, and then the server refuses the batch below.
      merge.abandoned = true;
      answer.ignore();
    } on Exception {
      // No connection, or three failed attempts: save it as a new issue.
    }
    return _saveAsNewIssue(docs, answerTimeout - clock.elapsed);
  }

  // ------------------------------------------------- with a connection

  /// Joins an open issue or opens a new one, in one transaction.
  Future<SubmitResult> _mergeOrCreate(
    ReportDocuments docs,
    _Merge merge,
  ) async {
    while (true) {
      final before = merge.attempts;
      try {
        final result = await _db.runTransaction((tx) {
          merge.attempts++;
          return _attempt(tx, docs, merge);
        }, maxAttempts: maxAttempts - merge.attempts);
        await hooks.afterCommit?.call();
        return result;
      } on FirebaseException catch (e) {
        // Another report joined the same issue a moment earlier: the rules
        // compare "count + 1" with the new count and refuse. The library
        // retries conflicts but never this error, so start again: the next
        // attempt reads the new count.
        final mayRetry =
            e.code == 'permission-denied' &&
            merge.attempts > before &&
            merge.attempts < maxAttempts;
        if (!mayRetry) rethrow;
      }
    }
  }

  Future<SubmitResult> _attempt(
    Transaction tx,
    ReportDocuments docs,
    _Merge merge,
  ) async {
    if (merge.abandoned || _isSignedOut(docs)) throw _AbandonedException();

    // An earlier send of this draft did reach the server: nothing to save.
    final saved = await _savedResult(docs, tx.get);
    if (saved != null) return saved;

    final target = canMerge(docs.issue.type)
        ? await _findTarget(tx, docs)
        : null;
    if (target == null) {
      await _readyToCommit(merge);
      _writeNewIssue(tx.set, docs);
      return const SubmitResult(SubmitOutcome.newIssue);
    }

    final userId = docs.report.userId;
    final reporterRef = _reporter(target.id, userId);
    final hasRecord = (await tx.get(reporterRef)).exists;
    // Issues from before SF-9 have no reporter records: look for an earlier
    // report of this resident, so that nobody is counted twice.
    final earlierReportId = hasRecord
        ? null
        : await _earlierReportId(target.id, userId);
    final counted = hasRecord || earlierReportId != null;

    await _readyToCommit(merge);
    final now = FieldValue.serverTimestamp();
    _writePhotosAndReport(tx.set, docs, issueId: target.id);
    if (!hasRecord) {
      tx.set(
        reporterRef,
        issueReporterToFirestore(
          reportId: earlierReportId ?? docs.report.id,
          createdAt: now,
        ),
      );
    }
    if (!counted) {
      tx.update(_issue(target.id), {
        'reportersCount': target.reportersCount + 1,
      });
    }
    return SubmitResult(
      counted ? SubmitOutcome.alreadyReported : SubmitOutcome.joined,
      status: target.status,
      reportersCount: target.reportersCount + (counted ? 0 : 1),
    );
  }

  /// The last step before the writes of an attempt.
  Future<void> _readyToCommit(_Merge merge) async {
    if (merge.abandoned) throw _AbandonedException();
    await hooks.beforeCommit?.call(merge.attempts);
  }

  /// The open issue this report joins, read inside the transaction.
  Future<Issue?> _findTarget(Transaction tx, ReportDocuments docs) async {
    final type = docs.issue.type;
    final point = LatLng(docs.issue.lat, docs.issue.lng);

    // A transaction can read documents but not run a query, so the query
    // alone would miss an issue that another phone is creating right now.
    // Every new issue writes the guard of its cell. Reading the guards
    // BEFORE the query makes Firestore run this attempt again when one of
    // them changed in the meantime. They are read together, because one after
    // another costs nine round trips on a slow network. The query must still
    // wait for ALL of them, so never move it into this Future.wait.
    if (!hooks.withoutGuards) {
      await Future.wait([
        for (final cell in mergeCellsAround(point.latitude, point.longitude))
          tx.get(
            _db
                .collection(Collections.mergeGuards)
                .doc(mergeGuardId(type, cell)),
          ),
      ]);
    }

    final found = await Future.wait([
      for (final cell in mergeCellsWithin(
        point.latitude,
        point.longitude,
        mergeRadiusMeters,
      ))
        _db
            .collection(Collections.issues)
            .where('geohash', isGreaterThanOrEqualTo: cell)
            // '~' comes after every geohash character.
            .where('geohash', isLessThan: '$cell~')
            // Never the local cache: it does not know new issues.
            .get(const GetOptions(source: Source.server)),
    ]);
    final nearby = [
      for (final part in found) ...part.docs.map(_issueOrNull).nonNulls,
    ];

    for (final candidate in matchingIssues(nearby, type: type, point: point)) {
      // Again inside the transaction: it may have been closed just now.
      final fresh = _issueOrNull(await tx.get(_issue(candidate.id)));
      if (fresh == null) continue;
      if (matchingIssues([fresh], type: type, point: point).isNotEmpty) {
        return fresh;
      }
    }
    return null;
  }

  Future<String?> _earlierReportId(String issueId, String userId) async {
    final earlier = await _db
        .collection(Collections.reports)
        .where('userId', isEqualTo: userId)
        .where('issueId', isEqualTo: issueId)
        .limit(1)
        .get(const GetOptions(source: Source.server));
    return earlier.docs.firstOrNull?.id;
  }

  // ------------------------------------------- without a server answer

  /// Saves the report as a new issue in one batch, like in Sprint 01. The
  /// batch waits on the device and also survives closing the app.
  Future<SubmitResult> _saveAsNewIssue(
    ReportDocuments docs,
    Duration patience,
  ) async {
    if (_isSignedOut(docs)) throw SignedOutException();
    final batch = _db.batch();
    _writeNewIssue(batch.set, docs);
    final commit = batch.commit();
    try {
      await commit.timeout(patience.isNegative ? Duration.zero : patience);
      return const SubmitResult(SubmitOutcome.newIssue);
    } on TimeoutException {
      // If the late transaction wins, the server refuses this batch. That is
      // no failure: the report is saved.
      commit.ignore();
      final queued = await _waitUntilQueued(docs.report.id);
      return SubmitResult(
        SubmitOutcome.savedOffline,
        isSafe: queued && _queueIsOnDisk && !_isSignedOut(docs),
      );
    } on FirebaseException {
      if (_isSignedOut(docs)) throw SignedOutException();
      final saved = await _savedResult(
        docs,
        (ref) => ref.get(const GetOptions(source: Source.server)),
      );
      if (saved == null) rethrow; // really refused
      return saved;
    }
  }

  /// False in emulator mode, where Firestore keeps everything in memory.
  bool get _queueIsOnDisk => _db.settings.persistenceEnabled ?? true;

  /// Whether the report is in Firestore's queue on this phone (NFR-12).
  Future<bool> _waitUntilQueued(String reportId) async {
    for (var i = 0; i < 20; i++) {
      try {
        final local = await _report(reportId)
            .get(const GetOptions(source: Source.cache));
        if (local.exists) return true;
      } on FirebaseException {
        // Not there yet.
      }
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    return false;
  }

  // ------------------------------------------------------------ editing

  /// One transaction that reads the report and its issue again: a crew member
  /// who closes the issue, or a resident who joins it at the same moment,
  /// makes it start again and see the new state.
  @override
  Future<EditOutcome> edit(
    Report report, {
    required IssueType type,
    required String description,
  }) async {
    var abandoned = false;
    final saving = _db.runTransaction((tx) async {
      if (abandoned) throw _AbandonedException();
      final saved = (await tx.get(_report(report.id))).data();
      if (saved == null) return EditOutcome.locked;
      final issue = _issueOrNull(
        await tx.get(_issue(saved['issueId'] as String)),
      );
      if (issue == null || issue.status != IssueStatus.received) {
        return EditOutcome.locked;
      }
      final newType = saved['type'] != type.code;
      if (newType) {
        if (!canChangeType(report, issue)) return EditOutcome.typeLocked;
        // Missing in issues from before SF-9.
        final record = await tx.get(_reporter(issue.id, report.userId));
        if (record.data()?['reportId'] != report.id) {
          return EditOutcome.typeLocked;
        }
      }
      await hooks.beforeCommit?.call(1);
      if (newType) tx.update(_issue(issue.id), {'type': type.code});
      tx.update(_report(report.id), {
        if (newType) 'type': type.code,
        'description': description,
      });
      return EditOutcome.saved;
    }, maxAttempts: maxAttempts);
    try {
      return await saving.timeout(answerTimeout);
    } on TimeoutException {
      abandoned = true;
      saving.ignore();
      rethrow;
    }
  }

  // ------------------------------------------------------------- shared

  /// How this report was saved, or null when the server does not have it.
  Future<SubmitResult?> _savedResult(
    ReportDocuments docs,
    Future<DocumentSnapshot<Map<String, dynamic>>> Function(
      DocumentReference<Map<String, dynamic>>,
    )
    read,
  ) async {
    final report = (await read(_report(docs.report.id))).data();
    if (report == null) return null;
    final issueId = report['issueId'] as String;
    if (issueId == docs.issue.id) {
      return const SubmitResult(SubmitOutcome.newIssue);
    }
    final issue = _issueOrNull(await read(_issue(issueId)));
    final record = await read(_reporter(issueId, docs.report.userId));
    return SubmitResult(
      record.data()?['reportId'] == docs.report.id
          ? SubmitOutcome.joined
          : SubmitOutcome.alreadyReported,
      status: issue?.status ?? IssueStatus.received,
      reportersCount: issue?.reportersCount ?? 1,
    );
  }

  /// [set] is the `set` of a transaction or of a batch.
  void _writeNewIssue(_SetDocument set, ReportDocuments docs) {
    final issue = docs.issue;
    final now = FieldValue.serverTimestamp();
    _writePhotosAndReport(set, docs, issueId: issue.id);
    set(_issue(issue.id), issueToFirestore(issue)..['createdAt'] = now);
    set(
      _reporter(issue.id, docs.report.userId),
      issueReporterToFirestore(reportId: docs.report.id, createdAt: now),
    );
    if (canMerge(issue.type) && !hooks.withoutGuards) {
      final cell = issue.geohash.substring(0, mergeCellPrecision);
      set(
        _db
            .collection(Collections.mergeGuards)
            .doc(mergeGuardId(issue.type, cell)),
        mergeGuardToFirestore(
          type: issue.type,
          cell: cell,
          issueId: issue.id,
          updatedAt: now,
        ),
      );
    }
  }

  /// All photos and the report in the same write: the server has all of them
  /// or none.
  void _writePhotosAndReport(
    _SetDocument set,
    ReportDocuments docs, {
    required String issueId,
  }) {
    // The security rules require createdAt / takenAt == request.time, so
    // the server writes the time, not the phone.
    final now = FieldValue.serverTimestamp();
    for (final photo in [docs.photo, ...docs.extraPhotos]) {
      set(
        _db.collection(Collections.photos).doc(photo.id),
        photoToFirestore(photo)
          ..['issueId'] = issueId
          ..['takenAt'] = now,
      );
    }
    set(
      _report(docs.report.id),
      reportToFirestore(docs.report)
        ..['issueId'] = issueId
        ..['createdAt'] = now,
    );
  }

  Issue? _issueOrNull(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) return null;
    try {
      return issueFromFirestore(doc.id, data);
    } on FormatException {
      return null; // a broken document must not block new reports
    }
  }

  @override
  Stream<List<Report>> watchMyReports(String userId) => _db
      .collection(Collections.reports)
      // Only an equality filter: Firestore indexes it automatically, so no
      // composite index is needed. A resident has few reports, so they are
      // sorted on the device. The security rules allow exactly this query.
      .where('userId', isEqualTo: userId)
      // Metadata changes too: "waiting to send" goes away when the server
      // confirms the write.
      .snapshots(includeMetadataChanges: true)
      .map((query) => newestFirst(query.docs.map(_reportOrNull).nonNulls));

  Report? _reportOrNull(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final pending = doc.metadata.hasPendingWrites;
    final data = Map<String, Object?>.of(doc.data());
    // A report sent offline has no server time yet (createdAt is null in
    // the local copy): show it with the device time until the server's.
    if (pending && data['createdAt'] == null) {
      data['createdAt'] = Timestamp.now();
    }
    try {
      return reportFromFirestore(doc.id, data, waitingToSend: pending);
    } on FormatException {
      return null; // a broken document must not hide the other reports
    }
  }
}
