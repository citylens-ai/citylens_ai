import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:citylens_ai/features/report/firestore_report_repository.dart';
import 'package:citylens_ai/features/report/geohash.dart';
import 'package:citylens_ai/features/report/report_repository.dart';
import 'package:citylens_ai/features/report/safe_report_repository.dart';
import 'package:citylens_ai/features/report/unsent_report_store.dart';
import 'package:citylens_ai/firebase/emulator_config.dart';
import 'package:citylens_ai/logic/geo.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/models/photo.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:latlong2/latlong.dart';

// SF-9 (duplicate merge) with the app's own FirestoreReportRepository, the
// real Firestore SDK and the security rules of firestore.rules.
//
// Two residents send a report at the same moment. A barrier holds both until
// each one has done all its reads, so the race happens every time. The late
// cases hold a transaction until the app has given up on it. Run it with
// tool/emulator/merge_race.dart, which loads the rules first.

const int _repeats = 20;

/// Only the Android emulator reaches this computer at this address.
const String _host = '10.0.2.2';
const String _database = 'projects/$emulatorProjectId/databases/(default)';

/// Size of a merge cell in degrees.
const double _cellLng = 360 / (1 << 18);
const double _cellLat = 180 / (1 << 17);

String _cellOf(LatLng p) =>
    encodeGeohash(p.latitude, p.longitude, precision: mergeCellPrecision);

LatLng _move(LatLng p, {double north = 0, double east = 0}) {
  const metersPerDegree = 6371000 * pi / 180;
  return LatLng(
    p.latitude + north / metersPerDegree,
    p.longitude + east / (metersPerDegree * cos(p.latitude * pi / 180)),
  );
}

/// The north-east corner of the cell of [p].
LatLng _cornerOf(LatLng p) => LatLng(
  (((p.latitude + 90) / _cellLat).floor() + 1) * _cellLat - 90,
  (((p.longitude + 180) / _cellLng).floor() + 1) * _cellLng - 180,
);

// ------------------------------------------------------------------ barrier

/// Lets nobody through until [parties] have arrived.
class _Barrier {
  _Barrier(this.parties);
  final int parties;
  int _arrived = 0;
  final _open = Completer<void>();

  Future<void> arrive() {
    if (++_arrived == parties) _open.complete();
    return _open.future.timeout(const Duration(seconds: 20));
  }
}

// ------------------------------------------------------------------ clients

/// What one client saw.
class _Sent {
  int attempts = 0;
  int milliseconds = 0;
  SubmitResult? result;
  Object? error;
}

class _Client {
  _Client(this.db, this.uid);
  final FirebaseFirestore db;
  final String uid;

  /// Sends one report through the app's repository. [barrier] holds the
  /// first attempt between its reads and its writes. [guards] false is the
  /// control without guards.
  Future<_Sent> send(
    LatLng point, {
    IssueType type = IssueType.pothole,
    _Barrier? barrier,
    bool guards = true,
    Duration answerTimeout = const Duration(seconds: 10),
    Future<void> Function(int attempt)? beforeCommit,
    Future<void> Function()? afterCommit,
  }) async {
    final sent = _Sent();
    final repository = FirestoreReportRepository(
      db,
      answerTimeout,
      SaveHooks(
        withoutGuards: !guards,
        afterCommit: afterCommit,
        beforeCommit: (attempt) async {
          sent.attempts = attempt;
          if (attempt == 1) await barrier?.arrive();
          await beforeCommit?.call(attempt);
        },
      ),
    );
    final clock = Stopwatch()..start();
    try {
      sent.result = await repository.submit(
        _newReport(repository, point, type),
      );
    } catch (e) {
      sent.error = e;
    }
    sent.milliseconds = clock.elapsedMilliseconds;
    return sent;
  }

  NewReport _newReport(
    ReportRepository repository,
    LatLng point,
    IssueType type,
  ) => NewReport(
    ids: repository.newIds(),
    userId: uid,
    type: type,
    severity: 3,
    lat: point.latitude,
    lng: point.longitude,
    description: 'race test',
    descriptionHe: '',
    descriptionAr: '',
    classificationPending: false,
    jpeg: _jpeg,
  );

  /// The app is closed while it sends, and opened again. [before] is the send
  /// of the closed app; [barrier] holds the send of the opened one. The two
  /// share only the folder on the phone and the ids in it.
  Future<_Sent> sendAcrossRestart(
    LatLng point, {
    required SaveHooks before,
    required Future<void> closed,
    _Barrier? barrier,
  }) async {
    final phone = Directory.systemTemp.createTempSync('race_unsent');
    final store = UnsentReportStore(privateFolder: () async => phone);
    final old = SafeReportRepository(
      FirestoreReportRepository(db, const Duration(seconds: 10), before),
      store: store,
    );
    old.submit(_newReport(old, point, IssueType.pothole)).ignore();
    await closed;

    final sent = _Sent();
    final clock = Stopwatch()..start();
    try {
      // The folder of the closed app, before it could still change it.
      final (:report, savedAt: _) = (await store.load(uid)).single;
      sent.result = await FirestoreReportRepository(
        db,
        const Duration(seconds: 10),
        SaveHooks(
          beforeCommit: (attempt) async {
            sent.attempts = attempt;
            if (attempt == 1) await barrier?.arrive();
          },
        ),
      ).submit(report);
    } catch (e) {
      sent.error = e;
    }
    sent.milliseconds = clock.elapsedMilliseconds;
    return sent;
  }
}

/// As large as a real photo.
final _jpeg = Uint8List(Photo.targetBytes);

// ---------------------------------------------------------- what was stored

/// One client for all checks: a new connection per request is slow.
final _http = http.Client();

/// Asks the emulator as administrator, apart from the clients under test.
Future<List<Map<String, dynamic>>> _query(
  String parent,
  Map<String, Object?> query,
) async {
  final response = await _http.post(
    Uri.parse('http://$_host:$firestoreEmulatorPort/v1/$parent:runQuery'),
    headers: {'Authorization': 'Bearer owner'},
    body: jsonEncode({'structuredQuery': query}),
  );
  if (response.statusCode != 200) throw StateError(response.body);
  return [
    for (final row in jsonDecode(response.body) as List)
      if ((row as Map)['document'] case final Map<String, dynamic> doc) doc,
  ];
}

Map<String, Object?> _filter(String field, String op, String value) => {
  'fieldFilter': {
    'field': {'fieldPath': field},
    'op': op,
    'value': {'stringValue': value},
  },
};

/// Issues near the points, and their counts, reports, photos and reporters.
Future<String> _stored(Iterable<LatLng> points) async {
  const root = '$_database/documents';
  final cells = {
    for (final p in points) ...mergeCellsAround(p.latitude, p.longitude),
  };
  final parts = await Future.wait([
    for (final cell in cells)
      _query(root, {
        'from': [
          {'collectionId': 'issues'},
        ],
        'where': {
          'compositeFilter': {
            'op': 'AND',
            'filters': [
              _filter('geohash', 'GREATER_THAN_OR_EQUAL', cell),
              _filter('geohash', 'LESS_THAN', '$cell~'),
            ],
          },
        },
      }),
  ]);

  Future<String> describe(Map<String, dynamic> issue) async {
    final id = (issue['name'] as String).split('/').last;
    final count = issue['fields']['reportersCount']['integerValue'];
    Future<int> linked(String collection) async => (await _query(root, {
      'select': {
        'fields': [
          {'fieldPath': 'issueId'},
        ],
      },
      'from': [
        {'collectionId': collection},
      ],
      'where': _filter('issueId', 'EQUAL', id),
    })).length;
    final (reports, photos, reporters) = await (
      linked('reports'),
      linked('photos'),
      _query('$root/issues/$id', {
        'from': [
          {'collectionId': 'reporters'},
        ],
      }),
    ).wait;
    return 'count=$count reports=$reports '
        'photos=$photos reporters=${reporters.length}';
  }

  final counts = await Future.wait([
    for (final part in parts)
      for (final issue in part) describe(issue),
  ]);
  return '${counts.length} issue(s): ${(counts..sort()).join(' | ')}';
}

/// A guard that an earlier issue left in the cell.
Future<void> _putGuard(LatLng point) async {
  final cell = _cellOf(point);
  final response = await _http.patch(
    Uri.parse(
      'http://$_host:$firestoreEmulatorPort/v1/$_database/documents/'
      'mergeGuards/pothole_$cell',
    ),
    headers: {'Authorization': 'Bearer owner'},
    body: jsonEncode({
      'fields': {
        'type': {'stringValue': 'pothole'},
        'geohash7': {'stringValue': cell},
        'issueId': {'stringValue': 'an-old-issue'},
        'updatedAt': {'timestampValue': '2026-12-01T08:00:00Z'},
      },
    }),
  );
  if (response.statusCode != 200) throw StateError(response.body);
}

// -------------------------------------------------------------------- setup

Future<_Client> _connect(String name, {String? email}) async {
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
  // Made-up accounts that exist only in the local Auth emulator.
  const password = 'race-test-only';
  final address = email ?? '$name@example.com';
  final user = email == null
      ? await auth.createUserWithEmailAndPassword(
          email: address,
          password: password,
        )
      : await auth.signInWithEmailAndPassword(
          email: address,
          password: password,
        );
  return _Client(db, user.user!.uid);
}

/// A new place for every run, 1 km from the others, so runs never meet.
/// The area is random: an app left over from an earlier, stopped test may
/// still be writing.
int _places = 0;
final double _area = 40000.0 * Random().nextInt(100);
LatLng _newPlace() {
  final n = _places++;
  return _move(
    const LatLng(32.71, 35.56),
    north: 1000.0 * (n % 20),
    east: _area + 1000.0 * (n ~/ 20),
  );
}

String _spread(Iterable<int> values) {
  final sorted = values.toList()..sort();
  return '${sorted.first}/${sorted[sorted.length ~/ 2]}/${sorted.last}';
}

/// Runs [body] [_repeats] times, prints one line of results, then checks that
/// EVERY run stored one of [expected] and that no client failed.
Future<void> _case(
  String name, {
  required Set<String> expected,
  required Future<(List<_Sent>, List<LatLng>)> Function(int run) body,
}) async {
  final all = <_Sent>[];
  final outcomes = <String, int>{};
  final errors = <String, int>{};
  void count(Map<String, int> map, String key) =>
      map.update(key, (n) => n + 1, ifAbsent: () => 1);
  final answers = <String, int>{};
  final attempts = <String, int>{};
  for (var run = 0; run < _repeats; run++) {
    final (results, points) = await body(run);
    all.addAll(results);
    count(outcomes, await _stored(points));
    for (final sent in results) {
      count(attempts, '${sent.attempts}');
      if (sent.error case final error?) {
        count(errors, '$error'.replaceAll('\n', ' '));
      }
      if (sent.result case final result?) {
        count(answers, '${result.outcome.name} ${result.reportersCount}');
      }
    }
  }
  debugPrint(
    'RACE | $name | runs=$_repeats | stored=$outcomes | answers=$answers | '
    'errors=$errors | attempts=$attempts | '
    'ms min/median/max=${_spread(all.map((r) => r.milliseconds))}',
    wrapWidth: 100000,
  );
  expect(errors, isEmpty, reason: name);
  expect(expected, containsAll(outcomes.keys), reason: name);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  if (!useFirebaseEmulator ||
      defaultTargetPlatform != TargetPlatform.android ||
      emulatorHost() != _host) {
    throw StateError(
      'REFUSED: run this only with tool/emulator/merge_race.dart, on an '
      'Android emulator with USE_FIREBASE_EMULATOR=true.',
    );
  }

  String issue({int count = 1, int reports = 1, int reporters = 1}) =>
      'count=$count reports=$reports photos=$reports reporters=$reporters';
  final together = {'1 issue(s): ${issue(count: 2, reports: 2, reporters: 2)}'};
  final apart = {'2 issue(s): ${issue()} | ${issue()}'};

  late _Client a, b, c, a2;
  setUpAll(() async {
    a = await _connect('race-a');
    b = await _connect('race-b');
    c = await _connect('race-c');
    // The resident of race-a again, on a second phone.
    a2 = await _connect('race-a2', email: 'race-a@example.com');
    expect(a2.uid, a.uid);
    expect({a.uid, b.uid, c.uid}, hasLength(3));
  });

  Future<List<_Sent>> race(
    (_Client, LatLng) first,
    (_Client, LatLng) second, {
    bool guards = true,
    IssueType type = IssueType.pothole,
  }) {
    final barrier = _Barrier(2);
    Future<_Sent> send((_Client, LatLng) one) =>
        one.$1.send(one.$2, type: type, barrier: barrier, guards: guards);
    return Future.wait([send(first), send(second)]);
  }

  void raceTest(
    String name,
    Set<String> expected,
    Future<(List<_Sent>, List<LatLng>)> Function(int run) body,
  ) => testWidgets(
    name,
    (_) => _case(name, expected: expected, body: body),
    timeout: const Timeout(Duration(minutes: 5)),
  );

  raceTest('6 control, no guards: a duplicate', apart, (_) async {
    final p = _newPlace();
    return (await race((a, p), (b, p), guards: false), [p]);
  });

  raceTest('1 same spot, no guard yet', together, (_) async {
    final p = _newPlace();
    return (await race((a, p), (b, p)), [p]);
  });

  raceTest('2 same spot, guard exists', together, (_) async {
    final p = _newPlace();
    await _putGuard(p);
    return (await race((a, p), (b, p)), [p]);
  });

  raceTest('3 neighbouring cells', together, (run) async {
    final corner = _cornerOf(_newPlace());
    // Across the east side, the north side and the corner of a cell,
    // 10 m and 29.5 m apart.
    final half = (run.isEven ? 10.0 : 29.5) / 2;
    final (n, e) = [
      (0.0, half),
      (half, 0.0),
      (half / sqrt2, half / sqrt2),
    ][run % 3];
    final from = _move(corner, north: -40, east: -40);
    final middle = run % 3 == 2
        ? corner
        : run % 3 == 0
        ? LatLng(from.latitude, corner.longitude)
        : LatLng(corner.latitude, from.longitude);
    final p = _move(middle, north: -n, east: -e);
    final q = _move(middle, north: n, east: e);
    expect(_cellOf(p), isNot(_cellOf(q)));
    expect(haversineMeters(p, q), closeTo(2 * half, 0.1));
    return (await race((a, p), (b, q)), [p, q]);
  });

  raceTest('4 far apart (500 m)', apart, (_) async {
    final p = _newPlace();
    final q = _move(p, east: 500);
    final results = await race((a, p), (b, q));
    expect(results.map((r) => r.attempts), [1, 1]);
    return (results, [p, q]);
  });

  final repeated = {'1 issue(s): ${issue(reports: 2)}'};
  raceTest('5a same resident, in turn', repeated, (_) async {
    final p = _newPlace();
    return ([await a.send(p), await a.send(p)], [p]);
  });

  raceTest('5b same resident, two phones at once', repeated, (_) async {
    final p = _newPlace();
    return (await race((a, p), (a2, p)), [p]);
  });

  // Not only new issues race: two reports can join the same open issue.
  raceTest(
    '7 two join an existing issue',
    {'1 issue(s): ${issue(count: 3, reports: 3, reporters: 3)}'},
    (_) async {
      final p = _newPlace();
      expect((await c.send(p)).error, isNull);
      return (await race((a, p), (b, p)), [p]);
    },
  );

  raceTest(
    '8 same resident joins on two phones',
    {'1 issue(s): ${issue(count: 2, reports: 3, reporters: 2)}'},
    (_) async {
      final p = _newPlace();
      expect((await c.send(p)).error, isNull);
      return (await race((a, p), (a2, p)), [p]);
    },
  );

  raceTest('9 boundary: 29.5 m joins', together, (run) async {
    final p = _newPlace();
    final q = run.isEven ? _move(p, north: 29.5) : _move(p, east: 29.5);
    final results = [await a.send(p), await b.send(q)];
    expect(results.last.result?.outcome, SubmitOutcome.joined);
    return (results, [p, q]);
  });

  raceTest('10 boundary: 30.5 m does not join', apart, (run) async {
    final p = _newPlace();
    final q = run.isEven ? _move(p, north: 30.5) : _move(p, east: 30.5);
    return ([await a.send(p), await b.send(q)], [p, q]);
  });

  raceTest('11 "other" at the same spot', apart, (_) async {
    final p = _newPlace();
    return (await race((a, p), (b, p), type: IssueType.other), [p]);
  });

  // -------------------------------------------------- the late transaction
  // The app gave up on the transaction and queued the batch with the same
  // ids. Whichever reaches the server first, the report is saved once.

  const patience = Duration(milliseconds: 1500);

  /// The transaction commits, but its answer comes after the batch was sent.
  Future<_Sent> transactionFirst(_Client client, LatLng p) async {
    final committed = Completer<void>(), release = Completer<void>();
    final sent = await client.send(
      p,
      answerTimeout: patience,
      afterCommit: () {
        committed.complete();
        return release.future;
      },
    );
    expect(committed.isCompleted, isTrue, reason: 'the transaction was first');
    await client.db.waitForPendingWrites(); // the batch: refused
    release.complete();
    expect(sent.result?.outcome, SubmitOutcome.savedOffline);
    return sent;
  }

  /// The batch reaches the server, and only then the transaction commits.
  Future<_Sent> batchFirst(_Client client, LatLng p) async {
    final release = Completer<void>();
    final sent = await client.send(
      p,
      answerTimeout: patience,
      beforeCommit: (attempt) async {
        if (attempt == 1) await release.future;
      },
    );
    await client.db.waitForPendingWrites(); // the batch: saved
    release.complete();
    await Future<void>.delayed(const Duration(seconds: 1)); // the late commit
    expect(sent.result?.outcome, SubmitOutcome.savedOffline);
    return sent;
  }

  final once = {'1 issue(s): ${issue()}'};
  final joinedOnce = {
    '1 issue(s): ${issue(count: 2, reports: 2, reporters: 2)}',
  };

  raceTest('12 late, new issue, transaction first', once, (_) async {
    final p = _newPlace();
    return ([await transactionFirst(a, p)], [p]);
  });

  raceTest('13 late, new issue, batch first', once, (_) async {
    final p = _newPlace();
    return ([await batchFirst(a, p)], [p]);
  });

  raceTest('14 late, joining, transaction first', joinedOnce, (_) async {
    final p = _newPlace();
    expect((await c.send(p)).error, isNull);
    return ([await transactionFirst(a, p)], [p]);
  });

  // The batch opens a second issue (known limit, R-26), and the late
  // transaction must not raise the count of the first one.
  raceTest('15 late, joining, batch first', apart, (_) async {
    final p = _newPlace();
    expect((await c.send(p)).error, isNull);
    return ([await batchFirst(a, p)], [p]);
  });

  // Both leave the phone at almost the same moment: either may win.
  raceTest('16 late, joining, no fixed order', {...joinedOnce, ...apart}, (
    run,
  ) async {
    final p = _newPlace();
    expect((await c.send(p)).error, isNull);
    final clock = Stopwatch()..start();
    final sent = await a.send(
      p,
      answerTimeout: patience,
      // Around the moment the app gives up, a little earlier or later.
      beforeCommit: (attempt) => attempt > 1
          ? Future.value()
          : Future.delayed(
              patience - clock.elapsed + Duration(milliseconds: 4 * run - 50),
            ),
    );
    await a.db.waitForPendingWrites();
    await Future<void>.delayed(const Duration(seconds: 1));
    return ([sent], [p]);
  });

  // ------------------------------------ closed while it shows "Sending…"
  // The draft on the phone is sent again with the same ids.

  /// The server has the report, but the app is closed before the answer.
  Future<_Sent> closedAfterSaving(_Client client, LatLng p) {
    final saved = Completer<void>();
    return client.sendAcrossRestart(
      p,
      closed: saved.future,
      before: SaveHooks(
        afterCommit: () {
          saved.complete();
          return Completer<void>().future; // the answer never comes
        },
      ),
    );
  }

  raceTest('17 closed after saving, new issue', once, (_) async {
    final p = _newPlace();
    return ([await closedAfterSaving(a, p)], [p]);
  });

  raceTest('18 closed after saving, joining', joinedOnce, (_) async {
    final p = _newPlace();
    expect((await c.send(p)).error, isNull);
    final sent = await closedAfterSaving(a, p);
    expect(sent.result?.outcome, SubmitOutcome.joined);
    return ([sent], [p]);
  });

  // The worst case: the first attempt is still on its way to the server while
  // the opened app sends the same report. Both are ready before one commits.
  raceTest('19 old attempt meets the new one, joining', joinedOnce, (_) async {
    final p = _newPlace();
    expect((await c.send(p)).error, isNull);
    final barrier = _Barrier(2);
    final reading = Completer<void>();
    final sent = await a.sendAcrossRestart(
      p,
      closed: reading.future,
      barrier: barrier,
      before: SaveHooks(
        beforeCommit: (attempt) async {
          if (attempt > 1) return;
          reading.complete();
          await barrier.arrive();
        },
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 500));
    return ([sent], [p]);
  });

  raceTest('20 sent later, while another resident reports', together, (
    _,
  ) async {
    final p = _newPlace();
    final barrier = _Barrier(2);
    final closed = Completer<void>();
    final results = await Future.wait([
      a.sendAcrossRestart(
        p,
        closed: closed.future,
        barrier: barrier,
        before: SaveHooks(
          // Nothing of the first attempt reaches the server. An Error ends
          // its transaction, like the lost connection of a closed app: one
          // that never ends would keep the documents locked.
          beforeCommit: (_) {
            closed.complete();
            throw StateError('the app was closed');
          },
        ),
      ),
      b.send(p, barrier: barrier),
    ]);
    return (results, [p]);
  });
}
