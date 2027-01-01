import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:citylens_ai/features/coverage/coverage_repository.dart';
import 'package:citylens_ai/features/coverage/firestore_coverage_repository.dart';
import 'package:citylens_ai/firebase/emulator_config.dart';
import 'package:citylens_ai/firebase/emulator_firebase.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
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

/// Between the app and the Firestore emulator, so that a test can cut the
/// connection. `disableNetwork()` is not enough: a transaction ignores it.
class _Relay {
  late final ServerSocket _server;
  final List<Socket> _open = [];
  bool isCut = false;

  int get port => _server.port;

  Future<void> start() async {
    _server = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((app) async {
      if (isCut) return app.destroy();
      final emulator = await Socket.connect('10.0.2.2', firestoreEmulatorPort);
      _open.addAll([app, emulator]);
      for (final (from, to) in [(app, emulator), (emulator, app)]) {
        unawaited(to.addStream(from).catchError((_) {}));
        unawaited(to.done.catchError((_) {}));
      }
    });
  }

  void cut() {
    isCut = true;
    for (final socket in _open) {
      socket.destroy();
    }
    _open.clear();
  }

  void restore() => isCut = false;
}

Future<Set<String>> _savedCells() async {
  final answer = await http.get(
    Uri.parse('$_documents/coverageCells'),
    headers: {'Authorization': 'Bearer owner'},
  );
  final documents = (jsonDecode(answer.body) as Map)['documents'] as List;
  return {
    for (final document in documents)
      ((document as Map)['name'] as String).split('/').last,
  };
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('saves with the time of the server, never later', (tester) async {
    await tester.runAsync(() async {
      final firebase = await connectToEmulators();
      final auth = firebase.auth;
      final user = await auth.createUserWithEmailAndPassword(
        email: 'coverage@example.com',
        password: 'emulator-only',
      );
      final uid = user.user!.uid;
      final repository = FirestoreCoverageRepository(firebase.firestore);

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
      await auth.signOut();
    });
  }, timeout: const Timeout(Duration(minutes: 3)));

  testWidgets('without a connection it fails, and nothing is sent later', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final relay = _Relay();
      await relay.start();
      final app = await Firebase.initializeApp(
        name: 'relay',
        options: emulatorOptions,
      );
      expect(app.options.projectId, emulatorProjectId);
      final auth = FirebaseAuth.instanceFor(app: app);
      await auth.useAuthEmulator(
        '10.0.2.2',
        authEmulatorPort,
        automaticHostMapping: false,
      );
      final db = FirebaseFirestore.instanceFor(app: app)
        ..useFirestoreEmulator(
          '127.0.0.1',
          relay.port,
          automaticHostMapping: false,
        );
      final user = await auth.createUserWithEmailAndPassword(
        email: 'coverage-relay@example.com',
        password: 'emulator-only',
      );
      await _setRole(user.user!.uid, 'crew');
      final repository = FirestoreCoverageRepository(db);
      await repository.saveScanned({'sv8wrq3'});

      relay.cut();
      final watch = Stopwatch()..start();
      await expectLater(
        repository.saveScanned({'sv8wrq4'}),
        throwsA(isNot(isA<CoverageRefused>())),
      );
      debugPrint('Failed after ${watch.elapsed}.');

      relay.restore();
      await Future<void>.delayed(const Duration(seconds: 15));
      expect(await _savedCells(), isNot(contains('sv8wrq4')));
      // The connection really is back.
      await repository.saveScanned({'sv8wrq5'});
      expect(await _savedCells(), containsAll(['sv8wrq3', 'sv8wrq5']));
      expect(await _savedCells(), isNot(contains('sv8wrq4')));
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}
