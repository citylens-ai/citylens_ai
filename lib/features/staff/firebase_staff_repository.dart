import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../firebase/second_auth.dart';
import 'staff_code.dart';
import 'staff_repository.dart';

/// [StaffRepository] without a server (free Spark plan).
///
/// Creating an account signs it in, so it happens in a second Firebase app
/// that is closed right after. The documents are written by the manager in the
/// normal app, and firestore.rules checks them.
class FirebaseStaffRepository implements StaffRepository {
  FirebaseStaffRepository({
    required this._firestore,
    required this._managerId,
    required this._openSecondAuth,
  });

  final FirebaseFirestore _firestore;
  final String? Function() _managerId;
  final Future<SecondAuth> Function() _openSecondAuth;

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

  @override
  Future<void> add(NewWorker worker) => _guard(() async {
    final second = await _openSecondAuth();
    var keepSignedIn = false;
    try {
      await _removeLeftover(second.auth, worker);
      // An earlier try did not get an answer: maybe it was finished.
      if (worker.uid case final uid? when await _exists(uid)) return;
      if (worker.uid == null) await _createAccount(second.auth, worker);
      try {
        await _save(worker);
      } catch (e) {
        debugPrint('Could not save the new worker: ${_nameOf(e)}');
        final bool finished;
        try {
          finished = await _exists(worker.uid!);
        } catch (_) {
          // The account stays signed in here, so the next try can finish it
          // or remove it.
          keepSignedIn = true;
          throw const StaffException(StaffFailure.unfinished);
        }
        if (finished) return;
        if (!await _deleteAccount(second.auth)) {
          keepSignedIn = true;
          throw const StaffException(StaffFailure.unfinished);
        }
        worker
          ..uid = null
          ..signInEmail = null;
        throw StaffException(
          e is FirebaseException && e.code == 'permission-denied'
              ? StaffFailure.notAllowed
              : StaffFailure.notCreated,
        );
      }
    } finally {
      if (!keepSignedIn) await second.auth.signOut();
      await second.close();
    }
  });

  /// The app was closed in the middle of an earlier try: its account is still
  /// signed in here. Without documents it is a half-made account, so it goes.
  Future<void> _removeLeftover(FirebaseAuth auth, NewWorker worker) async {
    final leftover = await auth.authStateChanges().first;
    if (leftover == null || leftover.uid == worker.uid) return;
    if (!await _exists(leftover.uid)) await _deleteAccount(auth);
    await auth.signOut();
  }

  /// Whether the documents of a worker were saved, asked from the server. A
  /// refusal means that it is there and is not a worker.
  Future<bool> _exists(String uid) async {
    try {
      final doc = await _users
          .doc(uid)
          .get(const GetOptions(source: Source.server))
          .timeout(_answerTime);
      return doc.exists;
    } on FirebaseException catch (e) {
      if (e.code == 'permission-denied') return true;
      rethrow;
    }
  }

  Future<bool> _deleteAccount(FirebaseAuth auth) async {
    try {
      await auth.currentUser?.delete();
      return true;
    } on FirebaseAuthException catch (e) {
      debugPrint('Could not remove a half-made account: ${e.code}');
      return false;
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

  /// Both documents or none. A transaction needs the server, so nothing is
  /// left waiting on the phone to be written later.
  Future<void> _save(NewWorker worker) async {
    final managerId = _managerId();
    if (managerId == null) throw const StaffException(StaffFailure.notAllowed);
    for (var tries = 0; tries < 3; tries++) {
      final saved = await _firestore
          .runTransaction((tx) async {
            if ((await tx.get(_code(worker.code))).exists) return false;
            tx
              ..set(_users.doc(worker.uid), {
                'name': worker.name,
                'role': 'crew',
                'createdAt': FieldValue.serverTimestamp(),
                'createdBy': managerId,
                'staffCode': worker.code,
                'active': true,
                'firstPassword': true,
              })
              ..set(_code(worker.code), {
                'uid': worker.uid,
                'email': worker.signInEmail,
              });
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
