import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// App Check for the Gemini calls that never blocks a call (Sprint 01).
///
/// Before every request, firebase_ai asks App Check for a token and does not
/// catch errors: on a phone without a registered debug token (or a release
/// build without Play Integrity) the request is never sent. This wrapper
/// returns null instead, and firebase_ai then sends the request without the
/// App Check header.
///
/// This is safe only because App Check is NOT enforced for AI Logic in
/// Sprint 01 (PRD section 11); AI Logic still answers only signed-in users.
/// In Sprint 01 it does not ask for a token at all ([realTokensEnabled]).
/// M6: set [realTokensEnabled] to true and enforce AI Logic in the console.
///
/// `implements FirebaseAppCheck`: a firebase_app_check update that adds
/// members will break the build; add them here (forwarding to [_inner]).
class LenientAppCheck implements FirebaseAppCheck {
  LenientAppCheck(this._inner, {this.useRealTokens = realTokensEnabled});

  /// Sprint 01: false, so no time is spent on App Check at all (a failing
  /// token request can take seconds). Set to true in M6, together with
  /// enforcing App Check for AI Logic in the console.
  static const bool realTokensEnabled = false;

  /// Whether firebase_ai asks for limited-use tokens. Must stay false while
  /// this class is used: firebase_ai then calls [getToken] (lenient) and
  /// never [getLimitedUseToken] (not lenient, see there). The Gemini call
  /// passes this value, so it cannot drift from what this class assumes.
  static const bool limitedUseTokens = false;

  final FirebaseAppCheck _inner;

  /// Whether to ask App Check for a real token (tests set it).
  final bool useRealTokens;

  @override
  Future<String?> getToken([bool? forceRefresh]) async {
    if (!useRealTokens) return null;
    final clock = Stopwatch()..start();
    try {
      final token = await _inner.getToken(forceRefresh);
      _debugLog('token received after ${clock.elapsed}');
      return token;
    } catch (e) {
      _debugLog(
        'no token after ${clock.elapsed}, sending the AI request without it '
        '(${e.runtimeType}: $e)',
      );
      return null;
    }
  }

  @override
  Future<AppCheckTokenResult?> getTokenResult([bool? forceRefresh]) async {
    if (!useRealTokens) return null;
    try {
      return await _inner.getTokenResult(forceRefresh);
    } catch (e) {
      _debugLog('no token result (${e.runtimeType}: $e)');
      return null;
    }
  }

  /// NOT lenient: a failure is passed on. Its return type is a non-null
  /// String, so it cannot return null like [getToken], and an empty string
  /// would be a fake token. It is never called, because we do not ask for
  /// limited-use tokens ([limitedUseTokens] is false); if that changes, this
  /// method must be made lenient first.
  @override
  Future<String> getLimitedUseToken() => _inner.getLimitedUseToken();

  @override
  Future<void> activate({
    WebProvider? providerWeb,
    AndroidAppCheckProvider providerAndroid =
        const AndroidPlayIntegrityProvider(),
    AppleAppCheckProvider providerApple = const AppleDeviceCheckProvider(),
    WindowsAppCheckProvider providerWindows = const WindowsDebugProvider(),
  }) => _inner.activate(
    providerWeb: providerWeb,
    providerAndroid: providerAndroid,
    providerApple: providerApple,
    providerWindows: providerWindows,
  );

  @override
  Future<void> setTokenAutoRefreshEnabled(bool isTokenAutoRefreshEnabled) =>
      _inner.setTokenAutoRefreshEnabled(isTokenAutoRefreshEnabled);

  @override
  Stream<String?> get onTokenChange => _inner.onTokenChange;

  @override
  Map<dynamic, dynamic> get pluginConstants => _inner.pluginConstants;

  @override
  FirebaseApp get app => _inner.app;

  @override
  set app(FirebaseApp value) => _inner.app = value;

  /// Debug builds only: timing and why there is no token. Never logs a token.
  static void _debugLog(String message) {
    if (kDebugMode) debugPrint('App Check: $message');
  }
}
