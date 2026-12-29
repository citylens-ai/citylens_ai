import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../auth/auth_repository.dart';

/// The build flag of SF-18 (FR-71): `--dart-define=GOOGLE_SIGN_IN=true`.
/// OFF by default, until the Firebase console is ready. What is missing, and
/// the order of the steps: docs/dev/google-sign-in.md.
const bool googleSignInFlag = bool.fromEnvironment('GOOGLE_SIGN_IN');

/// The iPhone needs its own setup (M6), so the flag works only on Android.
bool isGoogleSignInOn({
  bool flag = googleSignInFlag,
  TargetPlatform? platform,
}) => flag && (platform ?? defaultTargetPlatform) == TargetPlatform.android;

/// A Google account that the user picked: its fixed ID at Google, and a token
/// that proves it to Firebase.
typedef PickedGoogleAccount = ({String id, String idToken});

/// Lets the user pick a Google account on the phone. Firebase then checks the
/// token. Behind an interface, so tests and the emulators need no Google.
abstract class GoogleAccounts {
  /// Throws an [AuthException] when no account was picked.
  Future<PickedGoogleAccount> pick();

  /// Forgets the account, so the next sign-in asks again which one to use.
  Future<void> signOut();
}

/// The real one, with the google_sign_in package of the Flutter team.
class PluginGoogleAccounts implements GoogleAccounts {
  Future<void>? _ready;

  /// The plugin must be started once before any other call. The web client ID
  /// comes from google-services.json, so there is no ID in the code.
  Future<void> _initialize() async {
    try {
      await (_ready ??= GoogleSignIn.instance.initialize());
    } catch (_) {
      _ready = null; // try again at the next call
      rethrow;
    }
  }

  @override
  Future<PickedGoogleAccount> pick() async {
    try {
      await _initialize();
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token != null) return (id: account.id, idToken: token);
      debugPrint('Google sign-in: no ID token');
      throw const AuthException(AuthFailure.googleUnavailable);
    } on GoogleSignInException catch (e) {
      // A wrong fingerprint in the console also arrives as "canceled", so the
      // details are written to the log. They contain no token.
      debugPrint('Google sign-in: ${e.code.name} ${e.description}');
      throw AuthException(googleFailureFor(e.code, e.description));
    }
  }

  @override
  Future<void> signOut() async {
    await _initialize();
    await GoogleSignIn.instance.signOut();
  }
}

/// Turns an error of the plugin into an [AuthFailure].
@visibleForTesting
AuthFailure googleFailureFor(
  GoogleSignInExceptionCode code, [
  String? description,
]) => switch (code) {
  GoogleSignInExceptionCode.canceled ||
  GoogleSignInExceptionCode.interrupted => AuthFailure.googleCancelled,
  // No Google Play services, or a build without the console setup.
  GoogleSignInExceptionCode.clientConfigurationError ||
  GoogleSignInExceptionCode.providerConfigurationError =>
    AuthFailure.googleUnavailable,
  _
      when RegExp(
        'network|connection|offline',
        caseSensitive: false,
      ).hasMatch(description ?? '') =>
    AuthFailure.network,
  _ => AuthFailure.unknown,
};
