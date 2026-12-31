import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

/// The accounts of a made-up Firebase project, in memory. Several
/// [FakeServerAuth] can use it, like the two Firebase apps of a manager.
class FakeAuthServer {
  final Map<String, ({String uid, String password})> accounts = {};
  int _made = 0;

  /// Every email that got a reset link, in order.
  final List<String> resets = [];

  /// Thrown by the call with this name while it is set.
  final Map<String, FirebaseAuthException> errors = {};

  void add(String email, String password, {String? uid}) =>
      accounts[email] = (uid: uid ?? 'uid-${++_made}', password: password);

  /// Like opening the link of a new address.
  void openEmailLink(String from, String to) =>
      accounts[to] = accounts.remove(from)!;

  void answer(String call) {
    if (errors[call] case final error?) throw error;
  }
}

/// Just enough of [FirebaseAuth] for the staff tests. A method that is not
/// here throws, so a test cannot pass by accident.
class FakeServerAuth extends Fake implements FirebaseAuth {
  FakeServerAuth(this.server);

  final FakeAuthServer server;

  /// The addresses a password was tried with, in order.
  final List<String> tried = [];

  /// The addresses a confirmation link was sent to, in order.
  final List<String> emailLinks = [];

  _User? _user;

  @override
  User? get currentUser => _user;

  @override
  Stream<User?> authStateChanges() => Stream.value(_user);

  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    server.answer('create');
    if (server.accounts.containsKey(email)) {
      throw FirebaseAuthException(code: 'email-already-in-use');
    }
    server.add(email, password);
    return _signedIn(email);
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    tried.add(email);
    server.answer('signIn');
    if (server.accounts[email]?.password != password) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    return _signedIn(email);
  }

  UserCredential _signedIn(String email) =>
      _Credential(_user = _User(this, server.accounts[email]!.uid, email));

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    server.answer('reset');
    if (!server.accounts.containsKey(email)) {
      throw FirebaseAuthException(code: 'user-not-found');
    }
    server.resets.add(email);
  }

  @override
  Future<void> setLanguageCode(String? languageCode) async {}

  @override
  Future<void> signOut() async => _user = null;
}

class _Credential extends Fake implements UserCredential {
  _Credential(this.user);

  @override
  final User user;
}

class _User extends Fake implements User {
  _User(this._auth, this.uid, this.email);

  final FakeServerAuth _auth;

  @override
  final String uid;

  @override
  String email;

  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async => 'token';

  @override
  Future<UserCredential> reauthenticateWithCredential(
    AuthCredential credential,
  ) async {
    final password = (credential as EmailAuthCredential).password;
    if (_auth.server.accounts[email]?.password != password) {
      throw FirebaseAuthException(code: 'invalid-credential');
    }
    return _Credential(this);
  }

  @override
  Future<void> verifyBeforeUpdateEmail(
    String newEmail, [
    ActionCodeSettings? actionCodeSettings,
  ]) async {
    _auth.server.answer('verify');
    _auth.emailLinks.add(newEmail);
  }

  @override
  Future<void> reload() async {
    _auth.server.answer('reload');
    email = _auth.server.accounts.entries
        .firstWhere((entry) => entry.value.uid == uid)
        .key;
  }

  @override
  Future<void> delete() async {
    _auth.server.answer('delete');
    _auth.server.accounts.remove(email);
    _auth._user = null;
  }
}
