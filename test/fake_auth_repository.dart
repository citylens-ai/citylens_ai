import 'dart:async';

import 'package:citylens_ai/features/auth/auth_repository.dart';
import 'package:citylens_ai/features/auth/auth_validators.dart';
import 'package:citylens_ai/features/auth/app_user.dart';
import 'package:citylens_ai/features/auth/user_role.dart';

typedef _Account = ({
  // Null: a Google account without a password.
  String? password,
  UserRole role,
  String? name,
  String? language,
  // False until `users/{uid}` is written (see [FakeAuthRepository.signUp]).
  bool profileExists,
});

/// An in-memory [AuthRepository] for tests: no network, no Firebase.
/// It behaves like the Firebase one for the cases the app handles.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.googleAvailable = false}) {
    // One test account per role, created before the language existed.
    for (final role in UserRole.values) {
      _accounts['${role.name}@test.com'] = (
        password: testPassword,
        role: role,
        name: null,
        language: null,
        profileExists: true,
      );
    }
  }

  /// Whether this "build" has Google sign-in (SF-18).
  @override
  final bool googleAvailable;

  /// The Google account that the user picks. Null: the choice is closed.
  String? googleEmail;

  /// How many times the Google choice was opened.
  int googlePicks = 0;

  static const String testPassword = 'secret123';

  final Map<String, _Account> _accounts = {};
  final _changes = StreamController<AppUser?>.broadcast();
  AppUser? _current;

  /// Accounts whose email is verified.
  final Set<String> verified = {};

  /// Accounts whose link was opened outside the app: the app learns it only
  /// from [refreshAccount].
  final Set<String> openedLinks = {};

  int verificationEmails = 0;

  /// Workers with a code (SF-20): code -> sign-in email.
  final Map<String, String> staffCodes = {};

  /// Workers that a manager removed, and those with the first password.
  final Set<String> removed = {};
  final Set<String> withFirstPassword = {};

  /// New addresses that wait for their link: email -> new email.
  final Map<String, String> waitingEmails = {};

  /// Codes that asked for a password reset, in order.
  final List<String> codeResets = [];

  /// Adds a worker, as the manager's screen does.
  void addWorker(String email, {required String code, String? name}) {
    _accounts[email] = (
      password: testPassword,
      role: UserRole.crew,
      name: name,
      language: null,
      profileExists: true,
    );
    staffCodes[code] = email;
    withFirstPassword.add(email);
  }

  /// Like a manager who switches the access off or on, on another phone.
  void setRemoved(String email, bool value) {
    value ? removed.add(email) : removed.remove(email);
    _emitIfCurrent(email);
  }

  /// Accounts with a connected Google account.
  final Set<String> withGoogle = {};

  /// Emails that asked for a password reset, in order.
  final List<String> resetRequests = [];

  /// Language updates that failed because `users/{uid}` did not exist yet,
  /// like a Firestore `update` on a missing document.
  int failedLanguageUpdates = 0;

  /// When set, the next call fails with this reason (e.g. no network).
  AuthFailure? failNextWith;

  /// When set, [saveName] waits for it, like Firestore without a connection.
  Completer<void>? nameAnswer;

  /// How many times [saveName] and [changePassword] were called.
  int nameSaves = 0;
  int passwordChanges = 0;

  /// The name saved in the account (`users/{uid}.name`).
  String? nameOf(String email) => _accounts[email]?.name;

  /// Sets the name directly, as if it was saved on another device.
  void setNameOf(String email, String? name) {
    _update(email, name: name, clearName: name == null);
    _emitIfCurrent(email);
  }

  bool isPassword(String email, String password) =>
      _accounts[email]?.password == password;

  UserRole? roleOf(String email) => _accounts[email]?.role;

  /// The language saved in the account (`users/{uid}.language`).
  String? languageOf(String email) => _accounts[email]?.language;

  /// Like a developer changing `users/{uid}.role` in the Firebase console:
  /// a signed-in user gets the new role at once.
  void changeRole(String email, UserRole role) {
    _update(email, role: role);
    _emitIfCurrent(email);
  }

  /// Sets the account's language directly, as if it was saved on another
  /// device.
  void setLanguageOf(String email, String? language) =>
      _update(email, language: language, clearLanguage: language == null);

  void _update(
    String email, {
    String? password,
    UserRole? role,
    String? name,
    bool clearName = false,
    String? language,
    bool clearLanguage = false,
    bool? profileExists,
  }) {
    final a = _accounts[email]!;
    _accounts[email] = (
      password: password ?? a.password,
      role: role ?? a.role,
      name: clearName ? null : (name ?? a.name),
      language: clearLanguage ? null : (language ?? a.language),
      profileExists: profileExists ?? a.profileExists,
    );
  }

  @override
  Stream<AppUser?> userChanges() async* {
    yield _current; // like Firebase: the current state comes first
    yield* _changes.stream;
  }

  AppUser _userFor(String email) {
    final a = _accounts[email]!;
    return AppUser(
      uid: email,
      email: email,
      // Like the Firebase repository: no document yet -> resident, no
      // language.
      role: a.profileExists ? a.role : UserRole.resident,
      name: a.profileExists ? a.name : null,
      language: a.profileExists ? a.language : null,
      profileExists: a.profileExists,
      emailVerified: verified.contains(email),
      hasPassword: a.password != null,
      hasGoogle: withGoogle.contains(email),
      staffCode: staffCodes.entries
          .where((entry) => entry.value == email)
          .firstOrNull
          ?.key,
      active: !removed.contains(email),
      firstPassword: withFirstPassword.contains(email),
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
  Future<void> signIn({
    required String email,
    required String password,
    required String language,
  }) async {
    _maybeFail();
    final key = normalizeEmail(email);
    final account = _accounts[key];
    if (account == null || account.password != password) {
      throw const AuthException(AuthFailure.invalidCredentials);
    }
    _emit(_userFor(key));
  }

  @override
  Future<void> signInWithCode({
    required String code,
    required String password,
    required String language,
  }) => signIn(
    email: staffCodes[code] ?? 'nobody',
    password: password,
    language: language,
  );

  @override
  Future<void> sendPasswordResetByCode({required String code}) async {
    _maybeFail();
    codeResets.add(code);
  }

  @override
  Future<void> finishFirstPassword({required String uid}) async {
    _maybeFail();
    withFirstPassword.remove(uid); // in the fake, uid == email
    _emitIfCurrent(uid);
  }

  @override
  Future<String?> waitingEmail({required String code}) async =>
      waitingEmails[staffCodes[code]];

  @override
  Future<void> changeEmail({
    required String code,
    required String currentPassword,
    required String newEmail,
    required String language,
  }) async {
    _maybeFail();
    final email = _current!.email;
    if (!isPassword(email, currentPassword)) {
      throw const AuthException(AuthFailure.wrongCurrentPassword);
    }
    waitingEmails[email] = newEmail;
  }

  /// Like Firebase: the account is created and signed in first, and the app
  /// sees the user before `users/{uid}` exists. Only after a moment is the
  /// document written, with [language].
  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String language,
  }) async {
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
      name: null,
      language: null,
      profileExists: false,
    );
    _emit(_userFor(key)); // signed in, no document yet
    await Future<void>.delayed(Duration.zero); // let the app react to it
    _update(key, language: language, profileExists: true);
    _emitIfCurrent(key); // the document listener sees the new document
  }

  /// Like Firebase for a new Google account, or for one that already used
  /// Google.
  @override
  Future<void> signInWithGoogle({required String language}) async {
    googlePicks++;
    _maybeFail();
    final email = googleEmail;
    if (email == null) throw const AuthException(AuthFailure.googleCancelled);
    if (!_accounts.containsKey(email)) {
      _accounts[email] = (
        password: null,
        role: UserRole.resident,
        name: null,
        language: language,
        profileExists: true,
      );
    }
    withGoogle.add(email);
    verified.add(email);
    _emit(_userFor(email));
  }

  @override
  Future<void> linkGoogle({required String currentPassword}) async {
    _maybeFail();
    final email = _current!.email;
    if (!isPassword(email, currentPassword)) {
      throw const AuthException(AuthFailure.wrongCurrentPassword);
    }
    googlePicks++;
    if (googleEmail == null) {
      throw const AuthException(AuthFailure.googleCancelled);
    }
    if (withGoogle.contains(googleEmail)) {
      throw const AuthException(AuthFailure.googleInUse);
    }
    withGoogle.add(email);
    _emitIfCurrent(email);
  }

  @override
  Future<void> addPassword({required String newPassword}) async {
    _maybeFail();
    googlePicks++;
    final email = _current!.email;
    if (googleEmail == null) {
      throw const AuthException(AuthFailure.googleCancelled);
    }
    if (googleEmail != email) {
      throw const AuthException(AuthFailure.googleOtherAccount);
    }
    _update(email, password: newPassword);
    _emitIfCurrent(email);
  }

  @override
  Future<void> sendPasswordReset({required String email}) async {
    _maybeFail();
    resetRequests.add(normalizeEmail(email));
  }

  @override
  Future<void> signOut() async => _emit(null);

  @override
  Future<void> sendEmailVerification({required String language}) async {
    _maybeFail();
    verificationEmails++;
  }

  @override
  Future<void> refreshAccount() async {
    _maybeFail();
    final email = _current?.email;
    if (email == null) return;
    if (openedLinks.remove(email)) verified.add(email);
    _emitIfCurrent(email);
  }

  @override
  Future<void> saveName({required String uid, required String name}) async {
    nameSaves++;
    _maybeFail();
    await nameAnswer?.future;
    setNameOf(uid, name.isEmpty ? null : name); // in the fake, uid == email
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    passwordChanges++;
    _maybeFail();
    final email = _current!.email;
    if (!isPassword(email, currentPassword)) {
      throw const AuthException(AuthFailure.wrongCurrentPassword);
    }
    _update(email, password: newPassword);
  }

  /// How many times an identity was checked, and accounts deleted (SF-25).
  int identityChecks = 0;
  final List<String> deletedAccounts = [];

  /// The next deletion stops after the data, before the account itself.
  bool breakNextDeletion = false;

  /// An earlier deletion finished, but its answer never arrived.
  bool alreadyDeleted = false;

  @override
  Future<IdentityCheck> confirmIdentity({String? currentPassword}) async {
    identityChecks++;
    _maybeFail();
    final email = _current!.email;
    if (alreadyDeleted) {
      _emit(null);
      return IdentityCheck.alreadyDeleted;
    }
    if (currentPassword == null) {
      googlePicks++;
      if (googleEmail == null) {
        throw const AuthException(AuthFailure.googleCancelled);
      }
      if (googleEmail != email) {
        throw const AuthException(AuthFailure.googleOtherAccount);
      }
    } else if (!isPassword(email, currentPassword)) {
      throw const AuthException(AuthFailure.wrongCurrentPassword);
    }
    return IdentityCheck.confirmed;
  }

  @override
  Future<void> deleteAccount() async {
    _maybeFail();
    final email = _current!.email;
    if (breakNextDeletion) {
      breakNextDeletion = false;
      _update(email, profileExists: false);
      _emitIfCurrent(email);
      throw const AuthException(AuthFailure.deletionUnfinished);
    }
    _accounts.remove(email);
    deletedAccounts.add(email);
    _emit(null);
  }

  /// Like Firestore `update`: fails when the document does not exist.
  @override
  Future<void> saveLanguage({
    required String uid,
    required String languageCode,
  }) async {
    if (!_accounts[uid]!.profileExists) {
      failedLanguageUpdates++;
      throw StateError('users/$uid does not exist');
    }
    setLanguageOf(uid, languageCode); // in the fake, uid == email
    _emitIfCurrent(uid);
  }
}
