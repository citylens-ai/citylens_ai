import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../data/firestore_mappers.dart';
import '../auth/auth_repository.dart';
import '../auth/user_role.dart';

/// Deletes what Firestore knows about a resident (SF-25, FR-61).
///
/// The user document goes FIRST: the rules allow the other deletions only when
/// it is gone, so nobody can use them without really deleting the account.
/// Every step can run again. When it stops in the middle, the resident is still
/// signed in, or signs in again and gets a new empty document, and deletes
/// once more.
///
/// The issues, the blurred photos, the reports without their text and the
/// number of reporters stay: the village needs them.
class AccountDocuments {
  AccountDocuments(
    this._db, {
    this.answerTimeout = const Duration(seconds: 15),
  });

  final FirebaseFirestore _db;
  final Duration answerTimeout;

  /// In one transaction. Each write reads one other document in the rules, and
  /// Firestore allows 20 such reads in a transaction.
  static const int chunkSize = 10;

  /// Throws an [AuthException]: [AuthFailure.deletionUnfinished] when something
  /// was already deleted, anything else when nothing was.
  Future<void> delete(String uid) async {
    try {
      // Changes that wait on this phone go first: one that arrives later would
      // bring a text back.
      await _db.waitForPendingWrites().timeout(answerTimeout);
      await _deleteUser(uid);
    } on TimeoutException {
      throw const AuthException(AuthFailure.network);
    }
    try {
      await _clearReports(uid);
      await _deleteSeenIssues(uid);
    } on Exception {
      throw const AuthException(AuthFailure.deletionUnfinished);
    }
  }

  /// A transaction and not a plain delete: a plain one would wait on the phone
  /// without a connection, and run long after the resident was told "no".
  Future<void> _deleteUser(String uid) => _db
      .runTransaction((transaction) async {
        final user = _db.collection('users').doc(uid);
        final snapshot = await transaction.get(user);
        if (!snapshot.exists) return; // an earlier try came this far
        if (UserRole.fromName(snapshot.data()?['role']) != UserRole.resident) {
          throw const AuthException(AuthFailure.staffAccount);
        }
        transaction.delete(user);
      })
      .timeout(answerTimeout);

  Future<void> _clearReports(String uid) async {
    final reports = await _db
        .collection(Collections.reports)
        .where('userId', isEqualTo: uid)
        .get(const GetOptions(source: Source.server))
        .timeout(answerTimeout);
    await _inChunks(
      [
        for (final report in reports.docs)
          if (report.data()['description'] != '') report.reference,
      ],
      (transaction, report) => transaction.update(report, {'description': ''}),
    );
  }

  Future<void> _deleteSeenIssues(String uid) async {
    final seen = await _db
        .collection('users')
        .doc(uid)
        .collection(Collections.seenIssues)
        .get(const GetOptions(source: Source.server))
        .timeout(answerTimeout);
    await _inChunks([
      for (final entry in seen.docs) entry.reference,
    ], (transaction, entry) => transaction.delete(entry));
  }

  Future<void> _inChunks(
    List<DocumentReference<Map<String, dynamic>>> documents,
    void Function(Transaction, DocumentReference<Map<String, dynamic>>) write,
  ) async {
    for (var start = 0; start < documents.length; start += chunkSize) {
      await _db
          .runTransaction((transaction) async {
            for (final document in documents.skip(start).take(chunkSize)) {
              write(transaction, document);
            }
          })
          .timeout(answerTimeout);
    }
  }
}
