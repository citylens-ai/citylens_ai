import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../../data/firestore_mappers.dart';
import '../../firebase/default_firebase.dart';
import '../../models/issue.dart';
import '../../models/photo.dart';
import 'task_problem.dart';
import 'task_problem_repository.dart';

/// [TaskProblemRepository] on Cloud Firestore: `taskProblems/{issueId}`.
class FirestoreTaskProblemRepository implements TaskProblemRepository {
  FirestoreTaskProblemRepository([
    FirebaseFirestore? firestore,
    this.answerTimeout = const Duration(seconds: 10),
  ]) : _db = firestore ?? defaultFirestore();

  final FirebaseFirestore _db;
  final Duration answerTimeout;

  CollectionReference<Map<String, dynamic>> get _problems =>
      _db.collection(Collections.taskProblems);

  static TaskProblem? _fromSnapshot(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data();
    return data == null
        ? null
        : taskProblemFromFirestore(snapshot.id, {
            ...data,
            // Empty until the server answers: then it is the phone's time.
            'reportedAt': data['reportedAt'] ?? Timestamp.now(),
          });
  }

  @override
  Stream<List<TaskProblem>> watchUndecided() => _problems
      // One field: no composite index.
      .where(
        'state',
        whereIn: [ProblemState.waiting.code, ProblemState.postponed.code],
      )
      .snapshots()
      .map((query) {
        final problems = <TaskProblem>[];
        for (final doc in query.docs) {
          try {
            problems.add(_fromSnapshot(doc)!);
          } on FormatException catch (e) {
            // A reason of a later version must not hide the other problems.
            debugPrint('Problem left out: $e');
          }
        }
        return problems;
      });

  @override
  Stream<TaskProblem?> watchProblem(String issueId) =>
      _problems.doc(issueId).snapshots().map(_fromSnapshot);

  @override
  Future<TaskProblem?> getProblem(String issueId) async => _fromSnapshot(
    await _problems.doc(issueId).get(const GetOptions(source: Source.server)),
  );

  @override
  Future<void> report({
    required String issueId,
    required String userId,
    required ProblemReason reason,
    String? text,
    Uint8List? jpeg,
  }) {
    final serverTime = FieldValue.serverTimestamp();
    final batch = _db.batch();
    String? photoId;
    if (jpeg != null) {
      final photoRef = _db.collection(Collections.photos).doc();
      photoId = photoRef.id;
      final photo = Photo(
        id: photoRef.id,
        issueId: issueId,
        takenBy: userId,
        kind: PhotoKind.escalation,
        takenAt: DateTime.now(),
        jpeg: jpeg,
      );
      batch.set(photoRef, photoToFirestore(photo)..['takenAt'] = serverTime);
    }
    // set: it replaces a problem that was already decided.
    batch.set(
      _problems.doc(issueId),
      newTaskProblemToFirestore(
        issueId: issueId,
        reason: reason,
        reportedBy: userId,
        reportedAt: serverTime,
        text: text,
        photoId: photoId,
      ),
    );
    return batch.commit();
  }

  @override
  Future<DecisionOutcome> decide(
    TaskProblem problem,
    ProblemDecision decision, {
    required String managerId,
  }) => _db
      .runTransaction(
        (tx) => _attempt(tx, problem, decision, managerId),
        maxAttempts: 3,
      )
      .timeout(answerTimeout);

  Future<DecisionOutcome> _attempt(
    Transaction tx,
    TaskProblem seen,
    ProblemDecision decision,
    String managerId,
  ) async {
    final problemRef = _problems.doc(seen.issueId);
    final issueRef = _db.collection(Collections.issues).doc(seen.issueId);
    final issue = (await tx.get(issueRef)).data();
    final now = _fromSnapshot(await tx.get(problemRef));
    if (issue == null || issue['status'] == IssueStatus.fixed.code) {
      return DecisionOutcome.issueClosed;
    }
    // The manager decides about what is on the screen, nothing newer.
    if (now == null ||
        now.state != seen.state ||
        now.postponedUntil != seen.postponedUntil ||
        now.reportedBy != seen.reportedBy ||
        now.reportedAt != seen.reportedAt) {
      return DecisionOutcome.changedMeanwhile;
    }
    final serverTime = FieldValue.serverTimestamp();
    tx.update(problemRef, {
      'state': switch (decision) {
        BackToRoute() => ProblemState.route,
        Postpone() => ProblemState.postponed,
        CloseWithoutRepair() => ProblemState.closed,
      }.code,
      'postponedUntil': decision is Postpone
          ? Timestamp.fromDate(decision.until)
          : FieldValue.delete(),
      'decidedBy': managerId,
      'decidedAt': serverTime,
    });
    if (decision is CloseWithoutRepair) {
      tx.update(issueRef, issueNoRepairFields(closedAt: serverTime));
    }
    return DecisionOutcome.done;
  }
}
