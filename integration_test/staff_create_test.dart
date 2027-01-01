import 'dart:convert';

import 'package:citylens_ai/features/auth/auth_repository.dart';
import 'package:citylens_ai/features/auth/firebase_auth_repository.dart';
import 'package:citylens_ai/features/staff/firebase_staff_repository.dart';
import 'package:citylens_ai/features/staff/staff_repository.dart';
import 'package:citylens_ai/firebase/emulator_config.dart';
import 'package:citylens_ai/firebase/emulator_firebase.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';

// SF-21 (adding a worker) with the app's own FirebaseStaffRepository, the real
// Firebase SDK and the security rules, once with the rules of v0.2-week1 and
// once with firestore.rules. Run it with tool/emulator/staff_create.dart.

/// Only the Android emulator reaches this computer at this address.
const String _host = '10.0.2.2';
const String _documents =
    'http://$_host:$firestoreEmulatorPort/v1/projects/$emulatorProjectId/'
    'databases/(default)/documents';
const String _accounts =
    'http://$_host:$authEmulatorPort/identitytoolkit.googleapis.com/v1/'
    'projects/$emulatorProjectId/accounts:query';
const Map<String, String> _admin = {
  'authorization': 'Bearer owner',
  'content-type': 'application/json',
};

/// Asks tool/emulator/staff_create.dart to load the rules [which].
Future<void> _useRules(String which) async {
  final answer = await http.get(Uri.parse('http://$_host:8085/$which'));
  expect(answer.statusCode, 200, reason: answer.body);
}

/// Email to uid of every account in the Auth emulator.
Future<Map<String, String>> _allAccounts() async {
  final answer = await http.post(
    Uri.parse(_accounts),
    headers: _admin,
    body: '{}',
  );
  expect(answer.statusCode, 200, reason: answer.body);
  final users = (jsonDecode(answer.body) as Map)['userInfo'] as List? ?? [];
  return {
    for (final user in users.cast<Map<String, dynamic>>())
      user['email'] as String: user['localId'] as String,
  };
}

/// The fields of a document, past the rules, or null.
Future<Map<String, dynamic>?> _document(String path) async {
  final answer = await http.get(
    Uri.parse('$_documents/$path'),
    headers: _admin,
  );
  if (answer.statusCode == 404) return null;
  expect(answer.statusCode, 200, reason: answer.body);
  return (jsonDecode(answer.body) as Map)['fields'] as Map<String, dynamic>;
}

Future<int> _count(String collection) async {
  final answer = await http.get(
    Uri.parse('$_documents/$collection'),
    headers: _admin,
  );
  final body = jsonDecode(answer.body) as Map;
  return (body['documents'] as List? ?? []).length;
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late EmulatorServices services;
  late FirebaseStaffRepository staff;
  late String managerId;

  setUpAll(() async {
    services = await connectToEmulators();
    final manager = await services.auth.createUserWithEmailAndPassword(
      email: 'boss@example.com',
      password: 'emulator-only',
    );
    managerId = manager.user!.uid;
    final answer = await http.patch(
      Uri.parse('$_documents/users/$managerId'),
      headers: _admin,
      body: jsonEncode({
        'fields': {
          'role': {'stringValue': 'manager'},
          'email': {'stringValue': 'boss@example.com'},
        },
      }),
    );
    expect(answer.statusCode, 200, reason: answer.body);
    staff = FirebaseStaffRepository(
      firestore: services.firestore,
      managerId: () => services.auth.currentUser?.uid,
      openSecondAuth: openSecondEmulatorAuth,
    );
  });

  Future<StaffFailure?> add(NewWorker worker) async {
    try {
      await staff.add(worker);
      return null;
    } on StaffException catch (e) {
      return e.failure;
    }
  }

  /// Leaves an account signed in in the second app, as it is after the app was
  /// closed in the middle.
  Future<String> leave(String email) async {
    final second = await openSecondEmulatorAuth();
    final made = await second.createUserWithEmailAndPassword(
      email: email,
      password: 'emulator-only',
    );
    return made.user!.uid;
  }

  Future<void> expectFinished(NewWorker worker) async {
    final user = await _document('users/${worker.uid}');
    expect(user!['role'], {'stringValue': 'crew'});
    expect(user['staffCode'], {'stringValue': worker.code});
    expect(user['createdBy'], {'stringValue': managerId});
    final code = await _document('staffCodes/${worker.code}');
    expect(code!['uid'], {'stringValue': worker.uid});
    // What the manager sees really signs in.
    final second = await openSecondEmulatorAuth();
    final signedIn = await second.signInWithEmailAndPassword(
      email: worker.signInEmail!,
      password: worker.password,
    );
    expect(signedIn.user!.uid, worker.uid);
    await second.signOut();
    expect(services.auth.currentUser!.uid, managerId);
  }

  testWidgets('old rules: not created, and nothing is left', (_) async {
    await _useRules('old');
    for (final email in [null, 'worker@example.com']) {
      final worker = NewWorker(name: 'Test', email: email);
      expect(await add(worker), StaffFailure.notCreated);
      expect(worker.uid, isNull);
      expect((await _allAccounts()).keys, ['boss@example.com']);
      expect(await _count('users'), 1);
      expect(await _count('staffCodes'), 0);
    }
    expect(services.auth.currentUser!.uid, managerId);
  });

  testWidgets('old rules: an account of an earlier try is not '
      'deleted', (_) async {
    await _useRules('old');
    final uid = await leave('left-old@example.com');
    expect(await add(NewWorker(name: 'Test')), StaffFailure.notCreated);
    expect((await _allAccounts())['left-old@example.com'], uid);
  });

  testWidgets('old rules: a reset with a code is an error', (_) async {
    await _useRules('old');
    final auth = FirebaseAuthRepository(
      auth: services.auth,
      firestore: services.firestore,
    );
    await expectLater(
      auth.sendPasswordResetByCode(code: 'ABCD2345'),
      throwsA(isA<AuthException>()),
    );
    await _useRules('new');
    await auth.sendPasswordResetByCode(code: 'ABCD2345');
  });

  testWidgets('new rules: created, and the password works', (_) async {
    await _useRules('new');
    for (final email in [null, 'worker@example.com']) {
      final worker = NewWorker(name: 'Test', email: email);
      expect(await add(worker), isNull);
      await expectFinished(worker);
    }
  });

  testWidgets('the same worker: refused by the old rules, then created with '
      'the new ones', (_) async {
    await _useRules('old');
    final worker = NewWorker(name: 'Test', email: 'later@example.com');
    expect(await add(worker), StaffFailure.notCreated);
    await _useRules('new');
    expect(await add(worker), isNull);
    await expectFinished(worker);
  });

  testWidgets('new rules: the clean-up removes only a half-made '
      'account', (_) async {
    await _useRules('new');
    await leave('half@example.com');
    final worker = NewWorker(name: 'Test', email: 'next@example.com');
    expect(await add(worker), isNull);
    expect((await _allAccounts()).keys, isNot(contains('half@example.com')));

    final second = await openSecondEmulatorAuth();
    await second.signInWithEmailAndPassword(
      email: 'next@example.com',
      password: worker.password,
    );
    expect(await add(NewWorker(name: 'Test')), isNull);
    expect((await _allAccounts())['next@example.com'], worker.uid);
  });
}
