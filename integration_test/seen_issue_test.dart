import 'dart:typed_data';

import 'package:citylens_ai/data/firestore_issue_repository.dart';
import 'package:citylens_ai/features/report/firestore_report_repository.dart';
import 'package:citylens_ai/features/report/report_repository.dart';
import 'package:citylens_ai/features/village_map/firestore_seen_repository.dart';
import 'package:citylens_ai/features/village_map/seen_repository.dart';
import 'package:citylens_ai/firebase/emulator_config.dart';
import 'package:citylens_ai/firebase/emulator_firebase.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

// SF-22 ("I see it too") with the app's own repositories, the real Firestore
// SDK and the rules of firestore.rules: residents who tap at the same moment.
// Run it with the local emulators:
//
//   dart run tool/emulator/merge_race.dart emulator-5554 firestore.rules \
//     integration_test/seen_issue_test.dart

/// Only the Android emulator reaches this computer at this address.
const String _host = '10.0.2.2';

typedef _Client = ({FirebaseFirestore db, String uid});

Future<_Client> _connect(String name) async {
  final app = await Firebase.initializeApp(
    name: name,
    options: emulatorOptions,
  );
  if (app.options.projectId != emulatorProjectId) {
    throw StateError('REFUSED: project ${app.options.projectId}');
  }
  final auth = FirebaseAuth.instanceFor(app: app);
  await auth.useAuthEmulator(
    _host,
    authEmulatorPort,
    automaticHostMapping: false,
  );
  final db = FirebaseFirestore.instanceFor(app: app)
    ..settings = const Settings(persistenceEnabled: false)
    ..useFirestoreEmulator(
      _host,
      firestoreEmulatorPort,
      automaticHostMapping: false,
    );
  // A made-up account that exists only in the local Auth emulator.
  final user = await auth.createUserWithEmailAndPassword(
    email: '$name@example.com',
    password: 'emulator-only',
  );
  return (db: db, uid: user.user!.uid);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  late _Client reporter, b, c, d;
  setUpAll(() async {
    await connectToEmulators();
    [reporter, b, c, d] = [
      for (final name in ['seen-a', 'seen-b', 'seen-c', 'seen-d'])
        await _connect(name),
    ];
  });

  Future<String> newIssue(int place) async {
    final reports = FirestoreReportRepository(reporter.db);
    final ids = reports.newIds();
    final result = await reports.submit(
      NewReport(
        ids: ids,
        userId: reporter.uid,
        type: IssueType.pothole,
        severity: 3,
        lat: 32.5 + place * 0.01,
        lng: 35.5,
        description: '',
        descriptionHe: '',
        descriptionAr: '',
        classificationPending: false,
        jpeg: Uint8List(1000),
      ),
    );
    expect(result.outcome, SubmitOutcome.newIssue);
    return ids.issueId;
  }

  Future<SeenOutcome> mark(_Client client, String id) =>
      FirestoreSeenRepository(client.db)
          .markSeen(issueId: id, userId: client.uid);

  testWidgets('three residents at the same moment: each one counts once', (
    _,
  ) async {
    for (var place = 0; place < 8; place++) {
      final id = await newIssue(place);
      final outcomes = await Future.wait([
        for (final x in [b, c, d]) mark(x, id),
      ]);
      expect(outcomes, everyElement(SeenOutcome.counted));
      final issue = await FirestoreIssueRepository(reporter.db).getIssue(id);
      expect(issue!.reportersCount, 4);
    }
    expect(
      await FirestoreSeenRepository(b.db).watchSeen(b.uid).first,
      hasLength(8),
    );
  });

  testWidgets('two quick taps of one resident, and my own issue', (_) async {
    final id = await newIssue(20);
    final outcomes = await Future.wait([mark(b, id), mark(b, id)]);
    expect(
      outcomes,
      unorderedEquals([SeenOutcome.counted, SeenOutcome.alreadyCounted]),
    );
    expect(await mark(reporter, id), SeenOutcome.alreadyCounted);
    final issues = FirestoreIssueRepository(b.db);
    expect((await issues.getIssue(id))!.reportersCount, 2);

    // An open issue: its photo is refused, also to whoever is counted.
    await expectLater(
      issues.getPhoto((await issues.getIssue(id))!.photoId!),
      throwsA(
        isA<FirebaseException>().having(
          (e) => e.code,
          'code',
          'permission-denied',
        ),
      ),
    );
    // The query of the map is allowed.
    expect(await issues.watchFixedSince(DateTime(2026)).first, isEmpty);
  });
}
