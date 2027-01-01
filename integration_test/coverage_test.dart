import 'package:citylens_ai/features/coverage/coverage_repository.dart';
import 'package:citylens_ai/features/coverage/firestore_coverage_repository.dart';
import 'package:citylens_ai/firebase/emulator_config.dart';
import 'package:citylens_ai/firebase/emulator_firebase.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';

// SF-15 (the coverage map) with the app's own repository, the real Firestore
// SDK and the rules of firestore.rules. Run it with the local emulators:
//
//   dart run tool/emulator/merge_race.dart emulator-5554 firestore.rules \
//     integration_test/coverage_test.dart

/// Only the Android emulator reaches this computer at this address.
const String _documents =
    'http://10.0.2.2:$firestoreEmulatorPort/v1/projects/$emulatorProjectId'
    '/databases/(default)/documents';

/// "owner" is the administrator of the LOCAL emulator, which skips the rules.
Future<void> _setRole(String uid, String role) async {
  final answer = await http.patch(
    Uri.parse('$_documents/users/$uid'),
    headers: {'Authorization': 'Bearer owner'},
    body: '{"fields":{"role":{"stringValue":"$role"}}}',
  );
  expect(answer.statusCode, 200);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('saves with the time of the server, never later', (tester) async {
    await tester.runAsync(() async {
      final firebase = await connectToEmulators();
      final FirebaseFirestore db = firebase.firestore;
      final FirebaseAuth auth = firebase.auth;
      final user = await auth.createUserWithEmailAndPassword(
        email: 'coverage@example.com',
        password: 'emulator-only',
      );
      final uid = user.user!.uid;
      final repository = FirestoreCoverageRepository(db);

      await _setRole(uid, 'resident');
      await expectLater(
        repository.saveScanned({'sv8wrq0'}),
        throwsA(isA<CoverageRefused>()),
      );

      await _setRole(uid, 'manager');
      await repository.saveScanned({'sv8wrq0', 'sv8wrq1'});
      final cells = await repository.watchCells().first;
      expect({for (final cell in cells) cell.geohash}, {'sv8wrq0', 'sv8wrq1'});
      expect({for (final cell in cells) cell.lastScannedAt}, hasLength(1));

      // Without a connection it fails, and nothing is sent afterwards.
      await db.disableNetwork();
      await expectLater(repository.saveScanned({'sv8wrq2'}), throwsA(anything));
      await db.enableNetwork();
      await db.waitForPendingWrites();
      await Future<void>.delayed(const Duration(seconds: 3));
      final after = await db
          .collection('coverageCells')
          .get(const GetOptions(source: Source.server));
      expect({for (final doc in after.docs) doc.id}, {'sv8wrq0', 'sv8wrq1'});
      await auth.signOut();
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
