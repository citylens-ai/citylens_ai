import 'dart:async';

import 'package:citylens_ai/auth/auth_repository.dart';
import 'package:citylens_ai/auth/auth_validators.dart';
import 'package:citylens_ai/models/app_user.dart';
import 'package:citylens_ai/models/user_role.dart';

typedef _Account = ({String password, UserRole role, String? language});

/// An in-memory [AuthRepository] for tests: no network, no Firebase.
/// It behaves like the Firebase one for the cases the app handles.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository() {
    // One test account per role.
    for (final role in UserRole.values) {
      _accounts['${role.name}@test.com'] = (
        password: testPassword,
        role: role,
        language: null,
      );
    }
  }

  static const String testPassword = 'secret123';

  final Map<String, _Account> _accounts = {};
  final _changes = StreamController<AppUser?>.broadcast();
  AppUser? _current;

  /// Emails that asked for a password reset, in order.
  final List<String> resetRequests = [];

  /// When set, the next call fails with this reason (e.g. no network).
  AuthFailure? failNextWith;

  UserRole? roleOf(String email) => _accounts[email]?.role;

  /// The language saved in the account (`users/{uid}.language`).
  String? languageOf(String email) => _accounts[email]?.language;

  /// Like a developer changing `users/{uid}.role` in the Firebase console:
  /// a signed-in user gets the new role at once.
  void changeRole(String email, UserRole role) {
    final account = _accounts[email]!;
    _accounts[email] = (
      password: account.password,
      role: role,
      language: account.language,
    );
    _emitIfCurrent(email);
  }

  /// Sets the account's language directly, as if it was saved on another
  /// device.
  void setLanguageOf(String email, String? language) {
    final account = _accounts[email]!;
    _accounts[email] = (
      password: account.password,
      role: account.role,
      language: language,
    );
  }

  @override
  Stream<AppUser?> userChanges() async* {
    yield _current; // like Firebase: the current state comes first
    yield* _changes.stream;
  }

  AppUser _userFor(String email) {
    final account = _accounts[email]!;
    return AppUser(
      uid: email,
      email: email,
      role: account.role,
      language: account.language,
    );
  }

  void _emit(AppUser? user) {
    _current = user;
    _changes.add(user);
  }

  /// Like the Firestore document listener: a change to the signed-in
  /// account reaches the app.
  void _emitIfCurrent(String email) {
    if (_current?.email == email) _emit(_userFor(email));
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
    _emit(_userFor(key));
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
    _accounts[key] = (
      password: password,
      role: UserRole.resident,
      language: null,
    );
    _emit(_userFor(key));
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    _maybeFail();
    resetRequests.add(normalizeEmail(email));
  }

  @override
  Future<void> signOut() async => _emit(null);

  @override
  Future<void> saveLanguage({
    required String uid,
    required String languageCode,
  }) async {
    setLanguageOf(uid, languageCode); // in the fake, uid == email
    _emitIfCurrent(uid);
  }
}
