import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart';

// Settings of the local Firebase emulators (docs/dev/firebase-emulator.md).

/// True only in a DEBUG build started with
/// `--dart-define=USE_FIREBASE_EMULATOR=true`. Release and profile builds
/// ignore the flag, so they always use the real project.
const bool useFirebaseEmulator =
    kDebugMode && bool.fromEnvironment('USE_FIREBASE_EMULATOR');

/// The project of the emulators. Firebase reserves the "demo-" prefix for
/// projects that do not exist in the cloud: a request that misses the
/// emulator has no real data to reach.
const String emulatorProjectId = 'demo-citylens';

/// A second, NAMED Firebase app. The default app cannot be reused: on
/// Android it is created from google-services.json (the real project) before
/// any Dart code runs, and a different projectId passed to it is ignored.
const String emulatorAppName = 'emulator';

/// The same ports as in firebase.json.
const int authEmulatorPort = 9099;
const int firestoreEmulatorPort = 8080;

/// Made-up values in the format the SDK expects. Not a real key or app.
const FirebaseOptions emulatorOptions = FirebaseOptions(
  apiKey: 'fake-api-key',
  appId: '1:000000000000:android:0000000000000000000000',
  messagingSenderId: '000000000000',
  projectId: emulatorProjectId,
);

/// 10.0.2.2 is this computer as seen from the Android emulator; 127.0.0.1 is
/// for a phone with "adb reverse".
const String _hostOverride = String.fromEnvironment('FIREBASE_EMULATOR_HOST');

/// The emulators' address. Only local addresses are accepted (the same ones
/// the debug network_security_config.xml allows).
String emulatorHost({String override = _hostOverride}) {
  if (override.isEmpty) {
    return defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : '127.0.0.1';
  }
  if (override != '10.0.2.2' && override != '127.0.0.1') {
    throw ArgumentError.value(
      override,
      'FIREBASE_EMULATOR_HOST',
      'must be 10.0.2.2 or 127.0.0.1',
    );
  }
  return override;
}
