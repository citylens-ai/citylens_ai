import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/app_user.dart';
import 'auth_repository.dart';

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

  Future<void> signIn({required String email, required String password}) =>
      repository.signIn(email: email, password: password);

  Future<void> signUp({required String email, required String password}) =>
      repository.signUp(email: email, password: password);

  Future<void> sendPasswordReset({required String email}) =>
      repository.sendPasswordReset(email: email);

  Future<void> signOut() => repository.signOut();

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
