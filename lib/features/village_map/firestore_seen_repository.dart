import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/firestore_mappers.dart';
import '../../firebase/default_firebase.dart';
import '../../models/issue.dart';
import 'seen_repository.dart';

/// [SeenRepository] on Cloud Firestore. One transaction writes three
/// documents, and the security rules accept them only together:
/// - `issues/{id}`: reportersCount + 1
/// - `issues/{id}/reporters/{uid}`: this resident was counted (as in SF-9)
/// - `users/{uid}/seenIssues/{id}`: the resident's own list, for S-7
class FirestoreSeenRepository implements SeenRepository {
  FirestoreSeenRepository([
    FirebaseFirestore? firestore,
    this.answerTimeout = const Duration(seconds: 10),
    this._now = DateTime.now,
  ]) : _db = firestore ?? defaultFirestore();

  final FirebaseFirestore _db;
  final Duration answerTimeout;
  final DateTime Function() _now;

  static const int maxAttempts = 3;

  CollectionReference<Map<String, dynamic>> _seen(String userId) => _db
      .collection(Collections.users)
      .doc(userId)
      .collection(Collections.seenIssues);

  @override
  Stream<List<SeenIssue>> watchSeen(String userId) =>
      _seen(userId).snapshots().map(
        (query) => [
          for (final doc in query.docs)
            if (doc.data()['day'] case final Timestamp day)
              SeenIssue(issueId: doc.id, day: _localDay(day)),
        ],
      );

  /// The day is stored as midnight UTC, in every time zone.
  static DateTime _localDay(Timestamp stored) {
    final day = stored.toDate().toUtc();
    return DateTime(day.year, day.month, day.day);
  }

  @override
  Future<SeenOutcome> markSeen({
    required String issueId,
    required String userId,
  }) async {
    var abandoned = false;
    final saving = _save(issueId, userId, () => abandoned);
    try {
      return await saving.timeout(answerTimeout);
    } on TimeoutException {
      // No new attempt from now on. One that was already sent can still
      // succeed: then the map and S-7 show it, and a second tap finds it.
      abandoned = true;
      saving.ignore();
      rethrow;
    }
  }

  Future<SeenOutcome> _save(
    String issueId,
    String userId,
    bool Function() isAbandoned,
  ) async {
    // Reports of the Sprint 01 app have no reporter record.
    final earlier = await _db
        .collection(Collections.reports)
        .where('userId', isEqualTo: userId)
        .where('issueId', isEqualTo: issueId)
        .limit(1)
        .get(const GetOptions(source: Source.server));
    if (earlier.docs.isNotEmpty) return SeenOutcome.alreadyCounted;

    for (var attempt = 1; ; attempt++) {
      if (isAbandoned()) throw TimeoutException('No answer');
      try {
        return await _db.runTransaction(
          (tx) => _attempt(tx, issueId, userId),
          maxAttempts: maxAttempts,
        );
      } on FirebaseException catch (e) {
        // Two residents at the same moment: the rules compare "+ 1" with the
        // new count and refuse the second one. Read again (as in SF-9).
        if (e.code != 'permission-denied' || attempt == maxAttempts) rethrow;
      }
    }
  }

  Future<SeenOutcome> _attempt(
    Transaction tx,
    String issueId,
    String userId,
  ) async {
    final issueRef = _db.collection(Collections.issues).doc(issueId);
    final recordRef = issueRef.collection(Collections.reporters).doc(userId);
    final issue = (await tx.get(issueRef)).data();
    final record = await tx.get(recordRef);
    if (record.exists) return SeenOutcome.alreadyCounted;
    if (issue == null || issue['status'] == IssueStatus.fixed.code) {
      return SeenOutcome.closed;
    }
    final now = _now();
    tx
      ..update(issueRef, {
        'reportersCount': (issue['reportersCount'] as int) + 1,
      })
      ..set(recordRef, {'seen': true})
      ..set(_seen(userId).doc(issueId), {
        'day': Timestamp.fromDate(DateTime.utc(now.year, now.month, now.day)),
      });
    return SeenOutcome.counted;
  }
}
