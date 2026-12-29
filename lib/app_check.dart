import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

import 'firebase/default_firebase.dart';

/// Turns on Firebase App Check: every request to Firebase AI Logic carries
/// a token that proves it comes from our app, so nobody can use our Gemini
/// quota with a copied config.
///
/// Sprint 01 (PRD section 11): App Check is NOT enforced for any service,
/// so AI classification works on every phone. AI Logic instead answers only
/// signed-in users (authenticated-users mode), and the Gemini calls send no
/// App Check token (lib/features/report/lenient_app_check.dart). M6: set
/// LenientAppCheck.realTokensEnabled to true and enforce AI Logic.
///
/// - Debug builds use the DEBUG provider: the phone prints a debug token in
///   the log, which can be added in the Firebase console
///   ("Manage debug tokens").
/// - Release builds use Play Integrity (Android) and App Attest (iOS).
///   They do not pass yet (no Play Console app, no paid Apple account).
///   Full setup in M6.
///
/// Must run after Firebase.initializeApp and before any AI call. It never
/// throws: without App Check the app works, only the AI is refused.
Future<void> activateAppCheck() async {
  try {
    await defaultAppCheck().activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestProvider(),
    );
  } catch (e) {
    debugPrint('App Check is not active: $e');
  }
}
