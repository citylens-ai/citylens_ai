import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../features/auth/app_user.dart';
import '../features/auth/auth_repository.dart';

enum AuthStatus {
  /// App start: we do not know yet if someone is signed in.
  loading,
  signedOut,
  signedIn,
}

/// Holds the current user for the whole app (FR-1).
///
/// A [ChangeNotifier] tells its listeners "something changed"; [AuthScope]
/// below rebuilds every widget that reads it, so the screens always show
/// the current user and role.
class AuthController extends ChangeNotifier {
  AuthController(this.repository, {this.clock = DateTime.now}) {
    _subscription = repository.userChanges().listen(_onUser, onError: _onError);
  }

  final AuthRepository repository;

  /// The time, for the wait between verification emails. Tests pass a fake.
  final DateTime Function() clock;

  /// The wait between two verification emails (FR-72).
  static const Duration verificationInterval = Duration(seconds: 60);
  late final StreamSubscription<AppUser?> _subscription;

  AuthStatus _status = AuthStatus.loading;
  AppUser? _user;

  /// When the signed-in user last asked for a verification email. Kept here
  /// and not in the screen, so leaving the screen does not end the wait.
  DateTime? _verificationSentAt;

  AuthStatus get status => _status;
  AppUser? get user => _user;

  void _onUser(AppUser? user) {
    if (user?.uid != _user?.uid) _verificationSentAt = null;
    _user = user;
    _status = user == null ? AuthStatus.signedOut : AuthStatus.signedIn;
    notifyListeners();
  }

  /// The account document could not be read (for example it was blocked by
  /// the security rules). Without a known role the app must not open a
  /// home screen, so we sign out.
  void _onError(Object error) {
    debugPrint('Auth stream error: $error');
    // Already signed out: nothing to do, and no second signOut call.
    if (_status == AuthStatus.signedOut) return;
    _onUser(null);
    repository.signOut();
  }

  Future<void> signIn({
    required String email,
    required String password,
    required String language,
  }) => repository.signIn(email: email, password: password, language: language);

  Future<void> signInWithCode({
    required String code,
    required String password,
    required String language,
  }) => repository.signInWithCode(
    code: code,
    password: password,
    language: language,
  );

  Future<void> sendPasswordResetByCode({required String code}) =>
      repository.sendPasswordResetByCode(code: code);

  Future<void> signUp({
    required String email,
    required String password,
    required String language,
  }) => repository.signUp(email: email, password: password, language: language);

  bool get googleAvailable => repository.googleAvailable;

  Future<void> signInWithGoogle({required String language}) =>
      repository.signInWithGoogle(language: language);

  Future<void> linkGoogle({required String currentPassword}) =>
      repository.linkGoogle(currentPassword: currentPassword);

  Future<void> addPassword({required String newPassword}) =>
      repository.addPassword(newPassword: newPassword);

  Future<void> sendPasswordReset({required String email}) =>
      repository.sendPasswordReset(email: email);

  Future<void> signOut() => repository.signOut();

  bool get verificationSent => _verificationSentAt != null;

  /// How long to wait before the next verification email. Zero: now.
  Duration get verificationWait {
    final sentAt = _verificationSentAt;
    if (sentAt == null) return Duration.zero;
    final passed = clock().difference(sentAt);
    // A clock that was moved back must not make the wait longer.
    if (passed.isNegative || passed >= verificationInterval) {
      return Duration.zero;
    }
    return verificationInterval - passed;
  }

  /// Does nothing while [verificationWait] is not over. A failed email starts
  /// no wait.
  Future<void> sendEmailVerification({required String language}) async {
    if (verificationWait > Duration.zero) return;
    final uid = _user?.uid;
    await repository.sendEmailVerification(language: language);
    if (_user?.uid != uid) return; // signed out meanwhile
    _verificationSentAt = clock();
    notifyListeners();
  }

  /// Without a connection the user simply keeps what is known, so a failure
  /// is logged and not shown.
  Future<void> refreshAccount() async {
    try {
      await repository.refreshAccount();
    } catch (e) {
      debugPrint('Could not refresh the account: $e');
    }
  }

  /// Saves the name of the signed-in user; an empty one removes it (FR-57).
  Future<void> saveName(String name) async {
    final uid = _user?.uid;
    if (uid == null) throw const AuthException(AuthFailure.unknown);
    await repository.saveName(uid: uid, name: name);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    await repository.changePassword(
      currentPassword: currentPassword,
      newPassword: newPassword,
    );
    finishFirstPassword();
  }

  /// The worker changed the first password, or decided to keep it (SF-20).
  /// Not awaited: without a connection the answer waits on the phone. If it is
  /// lost, the message comes once more.
  void finishFirstPassword() {
    final user = _user;
    if (user == null || !user.firstPassword) return;
    unawaited(
      repository
          .finishFirstPassword(uid: user.uid)
          .catchError(
            (Object e) => debugPrint('Could not save the answer: $e'),
          ),
    );
  }

  /// The new address of the signed-in worker that waits for its link, or null.
  Future<String?> waitingEmail() async {
    final code = _user?.staffCode;
    return code == null ? null : repository.waitingEmail(code: code);
  }

  /// Only for a worker with a code (SF-20).
  Future<void> changeEmail({
    required String currentPassword,
    required String newEmail,
    required String language,
  }) async {
    final code = _user?.staffCode;
    if (code == null) throw const AuthException(AuthFailure.unknown);
    await repository.changeEmail(
      code: code,
      currentPassword: currentPassword,
      newEmail: newEmail,
      language: language,
    );
  }

  /// Saves [languageCode] in the signed-in account, if it differs from what
  /// the account already has. Does nothing when signed out. A failure (for
  /// example no network) only loses the account copy: the device copy is
  /// still saved, so it is logged and not shown.
  Future<void> saveLanguage(String languageCode) async {
    final user = _user;
    if (user == null || user.language == languageCode) return;
    // Right after sign-up the document may not exist yet. It is created
    // with the language, so there is nothing to update.
    if (!user.profileExists) return;
    try {
      await repository.saveLanguage(uid: user.uid, languageCode: languageCode);
    } catch (e) {
      debugPrint('Could not save the language in the account: $e');
    }
  }

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}

/// Makes the [AuthController] available to every widget below it.
///
/// `AuthScope.of(context)` returns the controller and also subscribes the
/// calling widget: it is rebuilt whenever the controller notifies.
class AuthScope extends InheritedNotifier<AuthController> {
  const AuthScope({
    super.key,
    required AuthController controller,
    required super.child,
  }) : super(notifier: controller);

  static AuthController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'No AuthScope above this widget.');
    return scope!.notifier!;
  }

  /// Like [of], but without subscribing. Use it in event handlers
  /// (onPressed), where a rebuild subscription makes no sense.
  static AuthController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'No AuthScope above this widget.');
    return scope!.notifier!;
  }
}
