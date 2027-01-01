import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../firebase/default_firebase.dart';
import '../delete_account/account_documents.dart';
import '../google_sign_in/google_accounts.dart';
import '../../locale_controller.dart' show appLanguageCodes;
import '../staff/staff_code.dart';
import '../staff/staff_emails.dart';
import 'app_user.dart';
import 'user_role.dart';
import 'auth_repository.dart';
import 'auth_validators.dart';

/// [AuthRepository] on Firebase Authentication (email + password, and Google
/// when the build has it) and Cloud Firestore. Both work on the free Spark plan.
///
/// Each account has a document `users/{uid}`:
/// `{email, role, createdAt, language, name?}`. The app creates it with
/// role "resident" and the current language; only a developer in the Firebase console can change the
/// role. The user may change only `name` and `language` (see firestore.rules).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    this._google,
  }) : _auth = auth ?? defaultAuth(),
       _firestore = firestore ?? defaultFirestore();

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  /// Null when Google sign-in is off in this build (SF-18).
  final GoogleAccounts? _google;

  late final StaffEmailStore _staffEmails = StaffEmailStore(_firestore);

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  /// Sends the current user to [userChanges] again. Firebase does not report a
  /// change of the account itself, such as a verified email, by itself.
  void Function()? _emitAgain;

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
      _emitAgain = null;
      if (user == null) {
        controller.add(null);
        return;
      }
      DocumentSnapshot<Map<String, dynamic>>? last;
      void emit() {
        final snap = last;
        if (snap == null) return;
        // The newest copy: `user` is from the moment of the sign-in.
        final current = _auth.currentUser;
        final account = current?.uid == user.uid ? current! : user;
        controller.add(
          AppUser(
            uid: account.uid,
            email: account.email ?? '',
            // While the document is still being created, the user is a
            // resident: the role with the fewest permissions.
            role: UserRole.fromName(snap.data()?['role']),
            name: _nameFrom(snap.data()?['name']),
            language: _languageFrom(snap.data()?['language']),
            profileExists: snap.exists,
            emailVerified: account.emailVerified,
            hasPassword: _has(account, EmailAuthProvider.PROVIDER_ID),
            hasGoogle: _has(account, GoogleAuthProvider.PROVIDER_ID),
            staffCode: _nameFrom(snap.data()?['staffCode']),
            active: snap.data()?['active'] != false,
            firstPassword: snap.data()?['firstPassword'] == true,
          ),
        );
      }

      _emitAgain = emit;
      docSub = _userDoc(user.uid).snapshots().listen(
        (snap) {
          last = snap;
          emit();
        },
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
    await _updateStaffEmail(credential.user!);
  });

  @override
  Future<void> signInWithCode({
    required String code,
    required String password,
    required String language,
  }) => _guard(() async {
    const wrong = AuthException(AuthFailure.invalidCredentials);
    final emails = await _staffEmails.read(code);
    if (emails == null) throw wrong;
    for (final email in emails.all) {
      final UserCredential credential;
      try {
        credential = await _auth.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } on FirebaseAuthException catch (e) {
        if (authFailureFor(e.code) != AuthFailure.invalidCredentials) rethrow;
        continue;
      }
      // An address the worker gave up can belong to somebody else now.
      if (credential.user!.uid != emails.uid) {
        await signOut();
        continue;
      }
      await _updateStaffEmail(credential.user!);
      return;
    }
    throw wrong;
  });

  /// The code of a worker leads to the address that really signs in: after the
  /// link of a new address was opened, or a change was undone. A failure is not
  /// a failed sign-in: the next one tries again.
  Future<void> _updateStaffEmail(User user) async {
    try {
      final code = (await _userDoc(user.uid).get()).data()?['staffCode'];
      final email = user.email;
      if (code is! String || email == null) return;
      await _staffEmails.setCurrent(code, email);
    } on FirebaseException catch (e) {
      debugPrint('Could not update the address of a code: ${e.code}');
    }
  }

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

  /// The answer never says whether the code exists or has an email.
  @override
  Future<void> sendPasswordResetByCode({required String code}) =>
      _guard(() async {
        final emails = await _staffEmails.read(code);
        for (final email in emails?.all ?? const <String>[]) {
          if (isHiddenEmail(email)) continue;
          try {
            await _auth.sendPasswordResetEmail(email: email);
          } on FirebaseAuthException catch (e) {
            if (authFailureFor(e.code, e.message) == AuthFailure.network) {
              rethrow;
            }
            debugPrint('No reset link was sent: ${e.code}');
          }
        }
      });

  @override
  bool get googleAvailable => _google != null;

  @override
  Future<void> signInWithGoogle({required String language}) => _guard(() async {
    final picked = await _google!.pick();
    final UserCredential credential;
    try {
      credential = await _auth.signInWithCredential(
        GoogleAuthProvider.credential(idToken: picked.idToken),
      );
    } on FirebaseAuthException catch (e) {
      // So the next try asks again which account to use.
      _forgetGoogleAccount();
      throw switch (e.code) {
        'user-disabled' => const AuthException(AuthFailure.accountDisabled),
        'account-exists-with-different-credential' => const AuthException(
          AuthFailure.accountHasPassword,
        ),
        _ => e,
      };
    }
    await _createUserDocOrSignOut(credential.user!, language);
  });

  static bool _has(User user, String providerId) =>
      user.providerData.any((info) => info.providerId == providerId);

  @override
  Future<void> linkGoogle({required String currentPassword}) =>
      _guard(() async {
        final user = await _checkCurrentPassword(currentPassword);
        final picked = await _google!.pick();
        try {
          await user.linkWithCredential(
            GoogleAuthProvider.credential(idToken: picked.idToken),
          );
        } on FirebaseAuthException catch (e) {
          _forgetGoogleAccount();
          throw switch (e.code) {
            'credential-already-in-use' ||
            'email-already-in-use' ||
            'account-exists-with-different-credential' => const AuthException(
              AuthFailure.googleInUse,
            ),
            _ => e,
          };
        }
        _emitAgain?.call();
      });

  @override
  Future<void> addPassword({required String newPassword}) => _guard(() async {
    final user = await _checkGoogleAgain();
    // Not linkWithCredential: with the same email the Auth emulator answers
    // "email-already-in-use", and so did some versions of the Android SDK
    // (firebase-android-sdk issue 5659).
    await user.updatePassword(newPassword);
    await user.reload();
    _emitAgain?.call();
  });

  /// Returns the signed-in user, or fails when another Google account than the
  /// connected one was picked.
  Future<User> _checkGoogleAgain() async {
    final google = _google;
    if (google == null) {
      throw const AuthException(AuthFailure.googleUnavailable);
    }
    final user = _auth.currentUser!;
    final picked = await google.pick();
    // Checked here and not only by Firebase: checking another account there
    // signs it in on the server, and that can replace the password of an
    // account whose email was never verified.
    final connected = user.providerData.firstWhere(
      (info) => info.providerId == GoogleAuthProvider.PROVIDER_ID,
    );
    if (picked.id != connected.uid) {
      _forgetGoogleAccount();
      throw const AuthException(AuthFailure.googleOtherAccount);
    }
    try {
      await user.reauthenticateWithCredential(
        GoogleAuthProvider.credential(idToken: picked.idToken),
      );
    } on FirebaseAuthException catch (e) {
      _forgetGoogleAccount();
      if (e.code != 'user-mismatch' && e.code != 'user-not-found') rethrow;
      throw const AuthException(AuthFailure.googleOtherAccount);
    }
    return user;
  }

  /// Runs since [confirmIdentity]. Firebase deletes an account only within 5
  /// minutes of it, and finding that out after the data was deleted would be
  /// too late.
  Stopwatch? _sinceIdentity;
  static const Duration _identityLifetime = Duration(minutes: 4);

  @override
  Future<IdentityCheck> confirmIdentity({String? currentPassword}) async {
    var answer = IdentityCheck.confirmed;
    await _guard(() async {
      final user = _auth.currentUser;
      if (user == null) throw const AuthException(AuthFailure.unknown);
      try {
        currentPassword == null
            ? await _checkGoogleAgain()
            : await _checkCurrentPassword(currentPassword);
      } on Exception {
        // For a deleted account Firebase says "wrong password".
        if (!await _isDeleted(user)) rethrow;
        await signOut();
        answer = IdentityCheck.alreadyDeleted;
        return;
      }
      _sinceIdentity = Stopwatch()..start();
    });
    return answer;
  }

  Future<bool> _isDeleted(User user) async {
    try {
      await user.reload();
      return false;
    } on FirebaseAuthException catch (e) {
      return e.code == 'user-not-found';
    }
  }

  /// The sign-in itself goes LAST. Until then the user can always sign in and
  /// try again, and a sign-in writes a new empty document when it is missing.
  @override
  Future<void> deleteAccount() => _guard(() async {
    final user = _auth.currentUser;
    if (user == null) throw const AuthException(AuthFailure.unknown);
    final since = _sinceIdentity;
    if (since == null || since.elapsed > _identityLifetime) {
      throw const AuthException(AuthFailure.identityExpired);
    }
    _sinceIdentity = null;
    await AccountDocuments(_firestore).delete(user.uid);
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      debugPrint('The account itself was not deleted: ${e.code}');
      if (e.code != 'user-not-found') {
        throw const AuthException(AuthFailure.deletionUnfinished);
      }
      await signOut();
      return;
    }
    _forgetGoogleAccount();
  });

  /// Google is signed out next to Firebase and not before it: a problem there
  /// (no Play services, no answer) must never keep the user signed in.
  @override
  Future<void> signOut() {
    _forgetGoogleAccount();
    return _auth.signOut();
  }

  void _forgetGoogleAccount() => unawaited(
    _google?.signOut().catchError(
      (Object e) => debugPrint('Google sign-out failed: $e'),
    ),
  );

  @override
  Future<void> sendEmailVerification({required String language}) =>
      _guard(() async {
        await _auth.setLanguageCode(language);
        await _auth.currentUser!.sendEmailVerification();
      });

  @override
  Future<void> refreshAccount() => _guard(() async {
    try {
      final before = _auth.currentUser?.email;
      await _auth.currentUser?.reload();
      final user = _auth.currentUser;
      if (user != null && user.email != before) {
        // The link of a new address was opened (SF-20). The rules look at the
        // address in the token, so a new token comes first.
        await user.getIdToken(true);
        await _updateStaffEmail(user);
      }
    } on FirebaseAuthException catch (e) {
      // Usually Firebase ends every sign-in from before the change.
      if (e.code != 'user-token-expired') rethrow;
      await signOut();
      return;
    }
    _emitAgain?.call();
  });

  @override
  Future<void> finishFirstPassword({required String uid}) =>
      _guard(() => _userDoc(uid).update({'firstPassword': false}));

  @override
  Future<String?> waitingEmail({required String code}) async {
    String? waiting;
    await _guard(
      () async => waiting = (await _staffEmails.read(code))?.newEmail,
    );
    return waiting;
  }

  /// The code learns the new address BEFORE the link is sent: if it were the
  /// other way round and the connection broke between them, opening the link
  /// would leave a code that no longer works.
  @override
  Future<void> changeEmail({
    required String code,
    required String currentPassword,
    required String newEmail,
    required String language,
  }) => _guard(() async {
    final user = await _checkCurrentPassword(currentPassword);
    final email = normalizeEmail(newEmail);
    await _staffEmails.setWaiting(code, email);
    try {
      await _auth.setLanguageCode(language);
      await user.verifyBeforeUpdateEmail(email);
    } on FirebaseAuthException {
      try {
        await _staffEmails.clearWaiting(code);
      } on FirebaseException catch (e) {
        // Harmless: the code tries this address in vain.
        debugPrint('Could not remove the waiting address: ${e.code}');
      }
      rethrow;
    }
  });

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
    final user = await _checkCurrentPassword(currentPassword);
    await user.updatePassword(newPassword);
  });

  /// Returns the signed-in user, or fails when the password is not the right
  /// one.
  Future<User> _checkCurrentPassword(String currentPassword) async {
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
    return user;
  }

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
      await signOut();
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
