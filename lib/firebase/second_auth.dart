import 'package:firebase_auth/firebase_auth.dart';

/// A second sign-in next to the one of the app (SF-21). Creating an account
/// signs it in, and the manager must stay signed in.
class SecondAuth {
  const SecondAuth(this.auth, this.close);

  final FirebaseAuth auth;

  /// Closes the second Firebase app. Call it always.
  final Future<void> Function() close;
}

/// The name of the second Firebase app.
const String secondAppName = 'new-worker';
