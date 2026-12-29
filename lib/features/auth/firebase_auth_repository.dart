import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../firebase/default_firebase.dart';
import '../../locale_controller.dart' show appLanguageCodes;
import 'app_user.dart';
import 'user_role.dart';
import 'auth_repository.dart';
import 'auth_validators.dart';

/// [AuthRepository] on Firebase Authentication (email + password) and
/// Cloud Firestore. Both work on the free Spark plan.
///
/// Each account has a document `users/{uid}`:
/// `{email, role, createdAt, language, name?}`. The app creates it with
/// role "resident" and the current language; only a developer in the Firebase console can change the
/// role. The user may change only `name` and `language` (see firestore.rules).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? defaultAuth(),
      _firestore = firestore ?? defaultFirestore();

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  @override
  Stream<AppUser?> userChanges() {
    // For each sign-in we listen to that user's document, so a role change
    // in the console reaches the app at once. On every auth change the
    // previous document listener is cancelled first ("switch" behaviour).
    late final StreamController<AppUser?> controller;
    StreamSubscription<User?>? authSub;
    StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? docSub;

    void onAuthChanged(User? user) {
      docSub?.cancel();
      docSub = null;
      if (user == null) {
        controller.add(null);
        return;
      }
      docSub = _userDoc(user.uid).snapshots().listen(
        (snap) => controller.add(
          AppUser(
            uid: user.uid,
            email: user.email ?? '',
            // While the document is still being created, the user is a
            // resident: the role with the fewest permissions.
            role: UserRole.fromName(snap.data()?['role']),
            name: _nameFrom(snap.data()?['name']),
            language: _languageFrom(snap.data()?['language']),
            profileExists: snap.exists,
          ),
        ),
        onError: (Object error) {
          // After a sign-out, the old document listener can still fail with
          // "permission-denied" before it is cancelled. That is not a real
          // error, and reporting it would sign out a second time.
          if (_auth.currentUser?.uid != user.uid) return;
          controller.addError(error);
        },
      );
    }

    controller = StreamController<AppUser?>(
      onListen: () {
        authSub = _auth.authStateChanges().listen(
          onAuthChanged,
          onError: controller.addError,
        );
      },
      onCancel: () async {
        await docSub?.cancel();
        await authSub?.cancel();
      },
    );
    return controller.stream;
  }

  @override
  Future<void> signIn({
    required String email,
    required String password,
    required String language,
  }) => _guard(() async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: normalizeEmail(email),
      password: password,
    );
    // Safety net: if an earlier sign-up stopped between creating the
    // account and writing its document, write the document now.
    await _createUserDocOrSignOut(credential.user!, language);
  });

  /// Sign-up has two steps: (1) create the Auth account, (2) write
  /// `users/{uid}`. If step 2 fails (no network, app closed), the account
  /// exists without a document, and a plain retry would only answer
  /// "email already in use". So:
  /// - when step 2 fails, we sign out and report the error;
  /// - on retry, "email already in use" with the right password and no
  ///   document means "finish the earlier sign-up": we write it now.
  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String language,
  }) => _guard(() async {
    final normalized = normalizeEmail(email);
    UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: normalized,
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code != 'email-already-in-use') rethrow;
      credential = await _resumeEarlierSignUp(normalized, password);
    }
    await _createUserDocOrSignOut(credential.user!, language);
  });

  /// Signs in to an account whose sign-up did not finish. Any other case
  /// (wrong password, or a complete account) is "email already in use", so
  /// sign-up never tells more than that.
  Future<UserCredential> _resumeEarlierSignUp(
    String email,
    String password,
  ) async {
    const inUse = AuthException(AuthFailure.emailAlreadyInUse);
    final UserCredential credential;
    try {
      credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } on FirebaseAuthException {
      throw inUse;
    }
    if ((await _userDoc(credential.user!.uid).get()).exists) {
      await _auth.signOut();
      throw inUse;
    }
    return credential;
  }

  @override
  Future<void> sendPasswordReset({required String email}) => _guard(() async {
    try {
      await _auth.sendPasswordResetEmail(email: normalizeEmail(email));
    } on FirebaseAuthException catch (e) {
      // Same answer whether or not the email has an account.
      if (e.code != 'user-not-found') rethrow;
    }
  });

  @override
  Future<void> signOut() => _auth.signOut();

  /// `update` and not `set`: it fails if the document does not exist, so it
  /// never creates a document without a role. firestore.rules allows the
  /// owner to change only `name` and `language`.
  @override
  Future<void> saveLanguage({
    required String uid,
    required String languageCode,
  }) => _userDoc(uid).update({'language': languageCode});

  @override
  Future<void> saveName({required String uid, required String name}) => _guard(
    () =>
        _userDoc(uid)
            .update({'name': name.isEmpty ? FieldValue.delete() : name}),
  );

  /// Firebase replaces a password only soon after a sign-in, so the current
  /// password is checked first. This also protects an unlocked phone.
  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _guard(() async {
    final user = _auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      throw const AuthException(AuthFailure.unknown);
    }
    try {
      await user.reauthenticateWithCredential(
        EmailAuthProvider.credential(email: email, password: currentPassword),
      );
    } on FirebaseAuthException catch (e) {
      if (e.code != 'invalid-credential' && e.code != 'wrong-password') rethrow;
      throw const AuthException(AuthFailure.wrongCurrentPassword);
    }
    await user.updatePassword(newPassword);
  });

  static String? _nameFrom(Object? value) =>
      value is String && value.trim().isNotEmpty ? value : null;

  /// Only the three app languages are accepted; anything else is "none".
  static String? _languageFrom(Object? value) =>
      appLanguageCodes.contains(value) ? value as String : null;

  /// Writes `users/{uid}` if it does not exist yet, already with the app
  /// [language]: an update right after sign-up would fail, because the app
  /// is signed in before this document exists. If the write fails, the user
  /// is signed out again: without the document the app does not know the
  /// role, and the next sign-up or sign-in will try again.
  Future<void> _createUserDocOrSignOut(User user, String language) async {
    try {
      final doc = _userDoc(user.uid);
      if ((await doc.get()).exists) return;
      // These exact fields are what firestore.rules allows on create.
      await doc.set({
        'email': user.email,
        'role': UserRole.resident.name,
        'createdAt': FieldValue.serverTimestamp(),
        'language': appLanguageCodes.contains(language) ? language : 'he',
      });
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }
  }

  /// Runs [action] and turns Firebase errors into [AuthException].
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuthException: ${e.code}');
      throw AuthException(authFailureFor(e.code, e.message));
    } on FirebaseException catch (e) {
      debugPrint('FirebaseException: ${e.plugin} ${e.code}');
      throw AuthException(
        e.code == 'unavailable' ? AuthFailure.network : AuthFailure.unknown,
      );
    }
  }

  /// Turns a Firebase Auth error into an [AuthFailure].
  ///
  /// Without a connection the Android SDK sometimes answers `unknown` or
  /// `internal-error` with the connection error only in the text, so these
  /// two codes are also checked by [message].
  @visibleForTesting
  static AuthFailure authFailureFor(String code, [String? message]) =>
      switch (code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' ||
        'user-disabled' => AuthFailure.invalidCredentials,
        'email-already-in-use' => AuthFailure.emailAlreadyInUse,
        'invalid-email' => AuthFailure.invalidEmail,
        'weak-password' ||
        'password-does-not-meet-requirements' => AuthFailure.weakPassword,
        'too-many-requests' => AuthFailure.tooManyRequests,
        'network-request-failed' => AuthFailure.network,
        'unknown' || 'internal-error' when _isConnectionError(message) =>
          AuthFailure.network,
        _ => AuthFailure.unknown,
      };

  static bool _isConnectionError(String? message) =>
      message != null &&
      RegExp(
        'failed to connect|unable to resolve host|timed? ?out',
        caseSensitive: false,
      ).hasMatch(message);
}
