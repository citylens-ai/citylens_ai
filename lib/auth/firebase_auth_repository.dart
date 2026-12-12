import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/app_user.dart';
import '../models/user_role.dart';
import 'auth_repository.dart';
import 'auth_validators.dart';

/// [AuthRepository] on Firebase Authentication (email + password) and
/// Cloud Firestore. Both work on the free Spark plan.
///
/// Each account has a document `users/{uid}`:
/// `{email, role, createdAt}`. The app creates it with role "resident";
/// only a manager in the Firebase console can change the role
/// (see firestore.rules).
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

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
          ),
        ),
        onError: controller.addError,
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
  Future<void> signIn({required String email, required String password}) =>
      _guard(() async {
        final credential = await _auth.signInWithEmailAndPassword(
          email: normalizeEmail(email),
          password: password,
        );
        // Safety net: if the app stopped between creating the account and
        // writing its document, write the document now.
        await _createUserDocIfMissing(credential.user!);
      });

  @override
  Future<void> signUp({required String email, required String password}) =>
      _guard(() async {
        final credential = await _auth.createUserWithEmailAndPassword(
          email: normalizeEmail(email),
          password: password,
        );
        await _createUserDocIfMissing(credential.user!);
      });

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

  Future<void> _createUserDocIfMissing(User user) async {
    final doc = _userDoc(user.uid);
    if ((await doc.get()).exists) return;
    // These exact fields are what firestore.rules allows on create.
    await doc.set({
      'email': user.email,
      'role': UserRole.resident.name,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  /// Runs [action] and turns Firebase errors into [AuthException].
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      debugPrint('FirebaseAuthException: ${e.code}');
      throw AuthException(_failureFor(e.code));
    } on FirebaseException catch (e) {
      debugPrint('FirebaseException: ${e.plugin} ${e.code}');
      throw AuthException(
        e.code == 'unavailable' ? AuthFailure.network : AuthFailure.unknown,
      );
    }
  }

  static AuthFailure _failureFor(String code) => switch (code) {
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' ||
    'user-disabled' => AuthFailure.invalidCredentials,
    'email-already-in-use' => AuthFailure.emailAlreadyInUse,
    'invalid-email' => AuthFailure.invalidEmail,
    'weak-password' => AuthFailure.weakPassword,
    'too-many-requests' => AuthFailure.tooManyRequests,
    'network-request-failed' => AuthFailure.network,
    _ => AuthFailure.unknown,
  };
}
