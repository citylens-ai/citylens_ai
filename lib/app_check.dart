import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

/// Turns on Firebase App Check: every request to Firebase AI Logic carries
/// a token that proves it comes from our app, so nobody can use our Gemini
/// quota with a copied config. App Check is ENFORCED for AI Logic only;
/// Firestore and Auth are not enforced (Sprint 01, PRD section 11).
///
/// - Debug builds use the DEBUG provider: on first start the phone prints a
///   debug token in the log, and we add it in the Firebase console
///   ("Manage debug tokens"). Only team phones are on that list.
/// - Release builds use Play Integrity (Android) and App Attest (iOS).
///   They do not pass yet (no Play Console app, no paid Apple account), so
///   classification falls back to manual choice there. Full setup in M6.
///
/// Must run after Firebase.initializeApp and before any AI call. It never
/// throws: without App Check the app works, only the AI is refused.
Future<void> activateAppCheck() async {
  try {
    await FirebaseAppCheck.instance.activate(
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
