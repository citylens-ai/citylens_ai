import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'emulator_config.dart';
import 'second_auth.dart';

/// The emulator's Auth and Firestore, given to the repositories by main.dart.
typedef EmulatorServices = ({FirebaseAuth auth, FirebaseFirestore firestore});

/// Connects a separate Firebase app to the local emulators, before any Auth
/// or Firestore call. Throws when the emulators are not running, so the app
/// never starts half connected.
Future<EmulatorServices> connectToEmulators() async {
  final host = emulatorHost();
  await _checkRunning(host, authEmulatorPort);
  await _checkRunning(host, firestoreEmulatorPort);

  final app = await Firebase.initializeApp(
    name: emulatorAppName,
    options: emulatorOptions,
  );
  if (app.options.projectId != emulatorProjectId) {
    throw StateError('Unexpected project: ${app.options.projectId}');
  }

  // automaticHostMapping: false, because the SDK turns 127.0.0.1 into
  // 10.0.2.2 on Android, which breaks a real phone with "adb reverse".
  final auth = FirebaseAuth.instanceFor(app: app);
  await auth.useAuthEmulator(
    host,
    authEmulatorPort,
    automaticHostMapping: false,
  );
  final firestore = FirebaseFirestore.instanceFor(app: app)
    // No local cache on disk: after an emulator reset, documents of an
    // earlier run must not come back.
    ..settings = const Settings(persistenceEnabled: false)
    ..useFirestoreEmulator(
      host,
      firestoreEmulatorPort,
      automaticHostMapping: false,
    );
  debugPrint('Firebase EMULATOR mode: ${app.options.projectId} at $host');
  return (auth: auth, firestore: firestore);
}

FirebaseAuth? _secondAuth;

/// See [OpenSecondAuth]. The same emulator and the same made-up project.
Future<FirebaseAuth> openSecondEmulatorAuth() async {
  // The emulator can be set only before the first use.
  if (_secondAuth case final open?) return open;
  final app = await Firebase.initializeApp(
    name: secondAppName,
    options: emulatorOptions,
  );
  final auth = FirebaseAuth.instanceFor(app: app);
  await auth.useAuthEmulator(
    emulatorHost(),
    authEmulatorPort,
    automaticHostMapping: false,
  );
  return _secondAuth = auth;
}

Future<void> _checkRunning(String host, int port) async {
  try {
    final socket = await Socket.connect(
      host,
      port,
      timeout: const Duration(seconds: 5),
    );
    socket.destroy();
  } on SocketException catch (e) {
    throw StateError(
      'No Firebase emulator at $host:$port (${e.message}). '
      'Start it first: docs/dev/firebase-emulator.md',
    );
  }
}
