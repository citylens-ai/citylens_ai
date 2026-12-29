import 'package:citylens_ai/features/google_sign_in/google_accounts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';

/// Just enough of [FirebaseAuth] for the repository tests. A method that is
/// not here throws, so a test cannot pass by accident.
class FakeFirebaseAuth extends Fake implements FirebaseAuth {
  FakeFirebaseAuth({this.uid = 'uid-1'}) {
    user = FakeUser(this);
  }

  final String uid;
  late final FakeUser user;

  /// Thrown by every call while it is set.
  FirebaseAuthException? error;

  int signOuts = 0;

  /// The calls that change the account, in order.
  final List<String> calls = [];

  /// Only the call with this name fails; null: every call.
  String? failOn;

  void answer(String call) {
    calls.add(call);
    if (failOn != null && failOn != call) return;
    if (error case final error?) throw error;
  }

  @override
  User? get currentUser => user;

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) async {
    answer('signIn ${credential.providerId}');
    return FakeUserCredential(user);
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    answer('signIn password');
    return FakeUserCredential(user);
  }

  @override
  Future<void> signOut() async => signOuts++;
}

class FakeUserCredential extends Fake implements UserCredential {
  FakeUserCredential(this.user);

  @override
  final User user;
}

class FakeUser extends Fake implements User {
  FakeUser(this._auth);

  final FakeFirebaseAuth _auth;

  @override
  String get uid => _auth.uid;

  @override
  String? email = 'someone@gmail.com';

  @override
  List<UserInfo> get providerData => [FakeGoogleInfo()];

  @override
  Future<UserCredential> reauthenticateWithCredential(
    AuthCredential credential,
  ) async {
    _auth.answer('check ${credential.providerId}');
    return FakeUserCredential(this);
  }

  @override
  Future<void> updatePassword(String newPassword) async =>
      _auth.answer('set password');

  @override
  Future<void> reload() async => _auth.answer('reload');

  @override
  Future<UserCredential> linkWithCredential(AuthCredential credential) async {
    _auth.answer('add ${credential.providerId}');
    return FakeUserCredential(this);
  }
}

class FakeGoogleInfo extends Fake implements UserInfo {
  @override
  String get providerId => 'google.com';

  @override
  String? get uid => 'google-1';
}

class FakeGoogleAccounts implements GoogleAccounts {
  /// The account the user picks. [FakeUser] is connected to 'google-1'.
  String id = 'google-1';

  int signOuts = 0;
  Object? signOutError;

  @override
  Future<PickedGoogleAccount> pick() async => (id: id, idToken: 'token');

  @override
  Future<void> signOut() async {
    signOuts++;
    if (signOutError case final error?) throw error;
  }
}
