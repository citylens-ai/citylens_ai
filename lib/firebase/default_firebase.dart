import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import 'emulator_config.dart';
import 'second_auth.dart';

// The ONLY file that touches the default Firebase app, which is the real
// project. Everything else asks here, and in emulator mode every function
// throws, so no code path can reach real data by accident.
// test/firebase_isolation_test.dart checks that nobody goes around it.

Future<void> initializeDefaultFirebase() async {
  refuseInEmulatorMode('The Firebase app');
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
}

FirebaseAuth defaultAuth() {
  refuseInEmulatorMode('FirebaseAuth');
  return FirebaseAuth.instance;
}

/// See [SecondAuth].
Future<SecondAuth> openSecondAuth() async {
  refuseInEmulatorMode('A second FirebaseAuth');
  final app = await Firebase.initializeApp(
    name: secondAppName,
    options: DefaultFirebaseOptions.currentPlatform,
  );
  return SecondAuth(FirebaseAuth.instanceFor(app: app), app.delete);
}

FirebaseFirestore defaultFirestore() {
  refuseInEmulatorMode('FirebaseFirestore');
  return FirebaseFirestore.instance;
}

FirebaseAppCheck defaultAppCheck() {
  refuseInEmulatorMode('FirebaseAppCheck');
  return FirebaseAppCheck.instance;
}

FirebaseAI defaultGoogleAI({bool? useLimitedUseAppCheckTokens}) {
  refuseInEmulatorMode('FirebaseAI');
  return FirebaseAI.googleAI(
    useLimitedUseAppCheckTokens: useLimitedUseAppCheckTokens,
  );
}

/// Throws a [StateError] when [emulatorMode] is on (tests set it).
void refuseInEmulatorMode(
  String service, {
  bool emulatorMode = useFirebaseEmulator,
}) {
  if (emulatorMode) {
    throw StateError(
      '$service of the real project was requested in emulator mode. '
      'Pass the emulator instance instead (lib/firebase/emulator_firebase.dart).',
    );
  }
}
