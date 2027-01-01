import 'package:firebase_auth/firebase_auth.dart';

/// Opens a second sign-in next to the one of the app (SF-21). Creating an
/// account signs it in, and the manager must stay signed in.
///
/// It is a second Firebase app that stays open until the app is closed, so
/// every call returns the same one. Deleting it would not work: on Android,
/// Firebase Auth then refuses a new app with the same name ("FirebaseApp was
/// deleted"), and a second worker could not be added.
typedef OpenSecondAuth = Future<FirebaseAuth> Function();

/// The name of the second Firebase app.
const String secondAppName = 'new-worker';
