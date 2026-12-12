import 'dart:async';

import 'package:citylens_ai/auth/auth_repository.dart';
import 'package:citylens_ai/auth/auth_validators.dart';
import 'package:citylens_ai/models/app_user.dart';
import 'package:citylens_ai/models/user_role.dart';

/// An in-memory [AuthRepository] for tests: no network, no Firebase.
/// It behaves like the Firebase one for the cases the app handles.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository() {
    // One test account per role.
    for (final role in UserRole.values) {
      _accounts['${role.name}@test.com'] = (password: testPassword, role: role);
    }
  }

  static const String testPassword = 'secret123';

  final Map<String, ({String password, UserRole role})> _accounts = {};
  final _changes = StreamController<AppUser?>.broadcast();
  AppUser? _current;

  /// Emails that asked for a password reset, in order.
  final List<String> resetRequests = [];

  /// When set, the next call fails with this reason (e.g. no network).
  AuthFailure? failNextWith;

  UserRole? roleOf(String email) => _accounts[email]?.role;

  /// Like a developer changing `users/{uid}.role` in the Firebase console:
  /// a signed-in user gets the new role at once.
  void changeRole(String email, UserRole role) {
    final account = _accounts[email]!;
    _accounts[email] = (password: account.password, role: role);
    if (_current?.email == email) {
      _emit(AppUser(uid: email, email: email, role: role));
    }
  }

  @override
  Stream<AppUser?> userChanges() async* {
    yield _current; // like Firebase: the current state comes first
    yield* _changes.stream;
  }

  void _emit(AppUser? user) {
    _current = user;
    _changes.add(user);
  }

  void _maybeFail() {
    final failure = failNextWith;
    failNextWith = null;
    if (failure != null) throw AuthException(failure);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    _maybeFail();
    final key = normalizeEmail(email);
    final account = _accounts[key];
    if (account == null || account.password != password) {
      throw const AuthException(AuthFailure.invalidCredentials);
    }
    _emit(AppUser(uid: key, email: key, role: account.role));
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    _maybeFail();
    final key = normalizeEmail(email);
    if (_accounts.containsKey(key)) {
      throw const AuthException(AuthFailure.emailAlreadyInUse);
    }
    if (password.length < minPasswordLength) {
      throw const AuthException(AuthFailure.weakPassword);
    }
    _accounts[key] = (password: password, role: UserRole.resident);
    _emit(AppUser(uid: key, email: key, role: UserRole.resident));
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    _maybeFail();
    resetRequests.add(normalizeEmail(email));
  }

  @override
  Future<void> signOut() async => _emit(null);
}
