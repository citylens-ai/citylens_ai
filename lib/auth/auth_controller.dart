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
  AuthController(this.repository) {
    _subscription = repository.userChanges().listen(_onUser, onError: _onError);
  }

  final AuthRepository repository;
  late final StreamSubscription<AppUser?> _subscription;

  AuthStatus _status = AuthStatus.loading;
  AppUser? _user;

  AuthStatus get status => _status;
  AppUser? get user => _user;

  void _onUser(AppUser? user) {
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

  Future<void> signUp({
    required String email,
    required String password,
    required String language,
  }) => repository.signUp(email: email, password: password, language: language);

  bool get googleAvailable => repository.googleAvailable;

  Future<void> signInWithGoogle({required String language}) =>
      repository.signInWithGoogle(language: language);

  Future<void> sendPasswordReset({required String email}) =>
      repository.sendPasswordReset(email: email);

  Future<void> signOut() => repository.signOut();

  /// Saves the name of the signed-in user; an empty one removes it (FR-57).
  Future<void> saveName(String name) async {
    final uid = _user?.uid;
    if (uid == null) throw const AuthException(AuthFailure.unknown);
    await repository.saveName(uid: uid, name: name);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => repository.changePassword(
    currentPassword: currentPassword,
    newPassword: newPassword,
  );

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
