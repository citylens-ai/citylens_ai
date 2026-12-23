import 'dart:async';

import 'package:flutter/widgets.dart';

import 'last_use_store.dart';
import 'session_limits.dart';

/// Signs the user out after [limit] without using the app (FR-65).
///
/// It knows nothing about Firebase or the login screen: the app tells it who
/// is signed in ([onUserChanged]) and gives it [signOut] and [sendWaiting].
///
/// While [isBlocked] is true, SessionGate shows a loading screen instead of
/// the app. It is true from the start until the first check is done, and
/// during an automatic sign-out, so private data is never built.
class SessionController extends ChangeNotifier {
  SessionController({
    required this.signOut,
    this.sendWaiting,
    this.onUse,
    this.store = const LastUseStore(),
    this.clock = DateTime.now,
    this.limit = inactivityLimit,
    this.sendLimit = sendWaitingLimit,
  }) {
    _load();
  }

  final Future<void> Function() signOut;

  /// Completes when everything that waits on the phone was sent.
  final Future<void> Function()? sendWaiting;

  /// Called on every use by a signed-in user, with the time.
  final void Function(DateTime now)? onUse;

  final LastUseStore store;
  final DateTime Function() clock;
  final Duration limit;
  final Duration sendLimit;

  DateTime? _lastUse;
  bool _loaded = false;
  bool _userKnown = false;
  String? _uid;
  bool _blocked = true;
  bool _expired = false;
  bool _signingOut = false;
  bool _signedOutForInactivity = false;
  bool _disposed = false;

  bool get isBlocked => _blocked;

  /// Why the login screen is open: true after an automatic sign-out, until
  /// the next login.
  bool get signedOutForInactivity => _signedOutForInactivity;

  Future<void> _load() async {
    _lastUse = await store.load();
    if (_disposed) return;
    _loaded = true;
    if (_userKnown) _firstCheck();
  }

  /// The app calls this on every login state change; [uid] is null when
  /// nobody is signed in. The first call is the state at the app start.
  void onUserChanged(String? uid) {
    if (!_userKnown || !_loaded) {
      _uid = uid;
      if (_userKnown) return; // still loading the time
      _userKnown = true;
      if (_loaded) _firstCheck();
      return;
    }
    if (uid == _uid) return;
    _uid = uid;
    // The old time belongs to the previous account.
    if (uid == null) {
      _onSignedOut();
    } else {
      _signedOutForInactivity = false;
      _record(clock());
      _unblock();
    }
  }

  void _firstCheck() => _uid == null ? _onSignedOut() : _checkUse();

  void _onSignedOut() {
    _lastUse = null;
    store.clear();
    if (_expired) _signedOutForInactivity = true;
    _expired = false;
    _unblock();
  }

  /// The app is on the screen again. Called before its first new frame.
  void onReturn() {
    if (_uid == null || !_loaded) return;
    _checkUse();
  }

  /// The app leaves the screen: it was in use until now.
  void onLeave() {
    if (_uid == null || _blocked) return;
    _use(clock());
  }

  /// First the check, and only then the new use is recorded.
  void _checkUse() {
    final last = _lastUse;
    final now = clock();
    // No saved time (an update of the app): counting starts now. A clock that
    // was moved back gives a negative time: counting starts again.
    if (_expired || (last != null && now.difference(last) >= limit)) {
      _expire();
      return;
    }
    _use(now);
    _unblock();
  }

  void _use(DateTime now) {
    _record(now);
    onUse?.call(now);
  }

  void _record(DateTime now) {
    _lastUse = now;
    store.save(now);
  }

  /// The old time stays saved until the user is really signed out, so if the
  /// app is closed here, the next start signs out again.
  Future<void> _expire() async {
    _expired = true;
    _blocked = true;
    notifyListeners();
    if (_signingOut) return;
    _signingOut = true;
    try {
      await sendWaiting?.call().timeout(sendLimit);
    } catch (e) {
      // No connection, or too slow. Firestore keeps what was not sent.
      debugPrint('Session: not everything was sent: $e');
    }
    try {
      if (_uid != null && !_disposed) await signOut();
      // onUserChanged(null) opens the login screen.
    } catch (e) {
      // Stay blocked; the next return to the app tries again.
      debugPrint('Session: sign-out failed: $e');
    } finally {
      _signingOut = false;
    }
  }

  void _unblock() {
    _blocked = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Makes the [SessionController] available to the widgets below it.
class SessionScope extends InheritedNotifier<SessionController> {
  const SessionScope({
    super.key,
    required SessionController controller,
    required super.child,
  }) : super(notifier: controller);

  static SessionController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    assert(scope != null, 'No SessionScope above this widget.');
    return scope!.notifier!;
  }
}
