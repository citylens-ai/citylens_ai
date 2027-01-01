import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../firebase/second_auth.dart';
import 'staff_code.dart';
import 'staff_repository.dart';

/// What the server has of a new worker.
enum _Saved {
  /// Both documents, with the expected values.
  yes,

  /// Nothing.
  no,

  /// Something else: not finished, and not safe to remove.
  unclear,
}

/// [StaffRepository] without a server (free Spark plan).
///
/// Creating an account signs it in, so it happens in a second Firebase app
/// and the new worker is signed out right after. The documents are written by the manager in the
/// normal app, and firestore.rules checks them.
class FirebaseStaffRepository implements StaffRepository {
  FirebaseStaffRepository({
    required this._firestore,
    required this._managerId,
    required this._openSecondAuth,
  });

  final FirebaseFirestore _firestore;
  final String? Function() _managerId;
  final OpenSecondAuth _openSecondAuth;

  static const Duration _answerTime = Duration(seconds: 20);

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  DocumentReference<Map<String, dynamic>> _code(String code) =>
      _firestore.collection('staffCodes').doc(code);

  @override
  Stream<List<StaffMember>> watchCrew() => _users
      .where('role', isEqualTo: 'crew')
      .snapshots()
      .map((snapshot) => sortedStaff(snapshot.docs.map(_member)));

  static StaffMember _member(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    String? text(String field) => switch (data[field]) {
      final String value when value.trim().isNotEmpty => value,
      _ => null,
    };
    return StaffMember(
      uid: doc.id,
      name: text('name'),
      email: text('email'),
      code: text('staffCode'),
      active: data['active'] != false,
      addedAt: switch (data['createdAt']) {
        final Timestamp at => at.toDate(),
        _ => null,
      },
    );
  }

  /// Returns only after both documents were read back from the server with the
  /// values of [worker]: the screen then shows a code and a password, and they
  /// must work. A refusal by the rules is never a success.
  @override
  Future<void> add(NewWorker worker) => _guard(() async {
    final second = await _openSecondAuth();
    try {
      await _addWith(second, worker);
      // Only now. After an error the account stays signed in here, so that the
      // next try can finish it or remove it.
      await second.signOut();
    } catch (e) {
      if (e is StaffException || worker.uid == null) rethrow;
      debugPrint('A new worker was not finished: ${_nameOf(e)}');
      throw const StaffException(StaffFailure.unfinished);
    }
  });

  Future<void> _addWith(FirebaseAuth auth, NewWorker worker) async {
    await _removeLeftover(auth, worker);
    if (worker.uid != null) {
      // An earlier try did not get an answer: maybe it was finished.
      switch (await _readBack(worker)) {
        case _Saved.yes:
          return;
        case _Saved.unclear:
          throw const StaffException(StaffFailure.unfinished);
        case _Saved.no:
          await _resumeAccount(auth, worker);
      }
    }
    if (worker.uid == null) await _createAccount(auth, worker);

    var answered = true;
    try {
      await _save(worker);
    } catch (e) {
      debugPrint('Could not save the new worker: ${_nameOf(e)}');
      answered = false;
    }
    final saved = await _readBack(worker);
    if (saved == _Saved.yes) return;
    // Saved, but it cannot be read: removing the account now could leave
    // documents without an account.
    if (answered || saved == _Saved.unclear) {
      throw const StaffException(StaffFailure.unfinished);
    }
    if (!await _removeAccount(auth, worker)) {
      throw const StaffException(StaffFailure.unfinished);
    }
    worker
      ..uid = null
      ..signInEmail = null;
    throw const StaffException(StaffFailure.notCreated);
  }

  /// What the server has of [worker]. Both documents are written together, so
  /// when one is refused, the other one still tells.
  Future<_Saved> _readBack(NewWorker worker) async {
    final [user, code] = await Future.wait([
      _dataOrRefused(_users.doc(worker.uid)),
      _dataOrRefused(_code(worker.code)),
    ]);
    if (user == null && code?['uid'] != worker.uid) return _Saved.no;
    final isUser =
        user != null &&
        user.remove('createdAt') is Timestamp &&
        mapEquals(user, _userData(worker, _managerId()));
    return isUser && mapEquals(code, _codeData(worker))
        ? _Saved.yes
        : _Saved.unclear;
  }

  /// Null when the document is not there, or when the rules refuse to show it.
  Future<Map<String, dynamic>?> _dataOrRefused(
    DocumentReference<Map<String, dynamic>> document,
  ) async {
    try {
      return (await _fromServer(document)).data();
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return null;
      rethrow;
    }
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> _fromServer(
    DocumentReference<Map<String, dynamic>> document,
  ) => document
      .get(const GetOptions(source: Source.server))
      .timeout(_answerTime);

  /// The app was closed in the middle of an earlier try: its account is still
  /// signed in here. Without documents it is a half-made account, so it goes.
  Future<void> _removeLeftover(FirebaseAuth auth, NewWorker worker) async {
    final leftover = await auth.authStateChanges().first;
    if (leftover == null || leftover.uid == worker.uid) return;
    if (!await _mayBelongToSomebody(leftover.uid)) {
      try {
        await leftover.delete();
      } on FirebaseAuthException catch (e) {
        // It stays signed in here for the next try.
        if (e.code == 'network-request-failed') rethrow;
        debugPrint('Could not remove a half-made account: ${e.code}');
      }
    }
    await auth.signOut();
  }

  /// Only for an account we know nothing about. Here a refusal means "do not
  /// delete": it can be the account of somebody who is not a worker.
  Future<bool> _mayBelongToSomebody(String uid) async {
    try {
      return (await _fromServer(_users.doc(uid))).exists;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return true;
      rethrow;
    }
  }

  /// False when the account may still be there.
  Future<bool> _removeAccount(FirebaseAuth auth, NewWorker worker) async {
    try {
      final account = auth.currentUser;
      if (account?.uid != worker.uid) return false;
      await account!.delete();
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('Could not remove a half-made account: ${e.code}');
      return false;
    }
  }

  /// Signs in again to the account of an earlier try. When it is gone (it was
  /// removed, and only the answer was lost), [worker] has no account again.
  Future<void> _resumeAccount(FirebaseAuth auth, NewWorker worker) async {
    try {
      await auth.signInWithEmailAndPassword(
        email: worker.signInEmail!,
        password: worker.password,
      );
    } on FirebaseAuthException catch (e) {
      const gone = {'user-not-found', 'invalid-credential', 'wrong-password'};
      if (!gone.contains(e.code)) rethrow;
      worker
        ..uid = null
        ..signInEmail = null;
    }
  }

  Future<void> _createAccount(FirebaseAuth auth, NewWorker worker) async {
    final addresses = worker.email == null
        ? [for (final domain in hiddenEmailDomains) newHiddenEmail(domain)]
        : [worker.email!];
    for (final (i, address) in addresses.indexed) {
      try {
        final account = await _createOrResume(auth, address, worker.password);
        worker
          ..uid = account.user!.uid
          ..signInEmail = address;
        return;
      } on FirebaseAuthException catch (e) {
        final refused = e.code == 'invalid-email';
        if (refused && i < addresses.length - 1) continue;
        rethrow;
      }
    }
  }

  /// When the answer of an earlier try was lost, the account is there with
  /// our random password. Any other account refuses the password, and is not
  /// touched.
  Future<UserCredential> _createOrResume(
    FirebaseAuth auth,
    String email,
    String password,
  ) async {
    try {
      return await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code != 'email-already-in-use') rethrow;
      try {
        return await auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        if (e.code == 'network-request-failed') rethrow;
        throw const StaffException(StaffFailure.emailInUse);
      }
    }
  }

  /// The document of a new worker, without the time of the server.
  static Map<String, Object?> _userData(NewWorker worker, String? managerId) =>
      {
        'name': worker.name,
        'role': 'crew',
        'createdBy': managerId,
        'staffCode': worker.code,
        'active': true,
        'firstPassword': true,
      };

  static Map<String, Object?> _codeData(NewWorker worker) => {
    'uid': worker.uid,
    'email': worker.signInEmail,
  };

  /// Both documents or none. A transaction needs the server, so nothing is
  /// left waiting on the phone to be written later.
  Future<void> _save(NewWorker worker) async {
    final managerId = _managerId();
    if (managerId == null) throw const StaffException(StaffFailure.notAllowed);
    for (var tries = 0; tries < 3; tries++) {
      final saved = await _firestore
          .runTransaction((tx) async {
            final taken = await tx.get(_code(worker.code));
            // Ours: an earlier attempt was saved and only its answer was lost.
            // Another code now would not be the one in the documents.
            if (taken.exists) return taken.data()?['uid'] == worker.uid;
            tx
              ..set(_users.doc(worker.uid), {
                ..._userData(worker, managerId),
                'createdAt': FieldValue.serverTimestamp(),
              })
              ..set(_code(worker.code), _codeData(worker));
            return true;
          }, timeout: _answerTime)
          .timeout(_answerTime + const Duration(seconds: 5));
      if (saved) return;
      worker.code = newStaffCode();
    }
    throw const StaffException(StaffFailure.unknown);
  }

  @override
  Future<void> setActive(String uid, {required bool active}) => _guard(
    () => _firestore
        .runTransaction(
          (tx) async => tx.update(_users.doc(uid), {'active': active}),
          timeout: _answerTime,
        )
        .timeout(_answerTime + const Duration(seconds: 5)),
  );

  /// Only the kind of an error: nothing about the worker may reach the log.
  static String _nameOf(Object e) =>
      e is FirebaseException ? e.code : '${e.runtimeType}';

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on StaffException {
      rethrow;
    } on TimeoutException {
      throw const StaffException(StaffFailure.network);
    } on FirebaseException catch (e) {
      debugPrint('Staff account: ${e.plugin} ${e.code}');
      throw StaffException(switch (e.code) {
        'network-request-failed' ||
        'unavailable' ||
        'deadline-exceeded' => StaffFailure.network,
        'invalid-email' => StaffFailure.emailRefused,
        'permission-denied' => StaffFailure.notAllowed,
        _ => StaffFailure.unknown,
      });
    }
  }
}
