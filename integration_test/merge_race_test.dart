import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:citylens_ai/features/report/geohash.dart';
import 'package:citylens_ai/firebase/emulator_config.dart';
import 'package:citylens_ai/logic/geo.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:latlong2/latlong.dart';

// SF-9 (duplicate merge), proof of the concurrency design.
//
// Two Firestore clients send a report at the same moment. A barrier holds
// both until each one has read the guards and run the nearby query, so the
// race happens every time. Run it with tool/emulator/merge_race.dart, which
// loads the test-only rules first. The transaction here is a prototype: the
// app does not use it yet.

const int _repeats = 20;
const int _maxAttempts = 3;
const double _mergeMeters = 30;
const String _type = 'pothole';

/// Only the Android emulator reaches this computer at this address.
const String _host = '10.0.2.2';
const String _database = 'projects/$emulatorProjectId/databases/(default)';

// ------------------------------------------------------------------ geohash

/// Size of a geohash cell with 7 characters: 35 bits, 18 of them for the
/// longitude and 17 for the latitude.
const double _cellLng = 360 / (1 << 18);
const double _cellLat = 180 / (1 << 17);

String _cellOf(LatLng p) =>
    encodeGeohash(p.latitude, p.longitude, precision: 7);

/// The cell of [p] and its 8 neighbours.
Set<String> _cellsAround(LatLng p) => {
  for (final dLat in [-1, 0, 1])
    for (final dLng in [-1, 0, 1])
      _cellOf(
        LatLng(p.latitude + dLat * _cellLat, p.longitude + dLng * _cellLng),
      ),
};

/// The 1 to 4 cells that the 30 m circle around [p] can touch.
Set<String> _cellsInReach(LatLng p) => {
  for (final north in [-_mergeMeters - 1, _mergeMeters + 1])
    for (final east in [-_mergeMeters - 1, _mergeMeters + 1])
      _cellOf(_move(p, north: north, east: east)),
};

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

// ---------------------------------------------------------------- prototype

class _Result {
  int attempts = 0;
  int reads = 0;
  int milliseconds = 0;
  int denied = 0;
  String? issueId;
  bool merged = false;
  Object? error;

  @override
  String toString() =>
      'attempts=$attempts reads=$reads ms=$milliseconds '
      '${error ?? (merged ? 'joined' : 'new issue')}';
}

class _Client {
  _Client(this.name, this.db, this.uid);
  final String name;
  final FirebaseFirestore db;
  final String uid;

  /// Sends one report like the SF-9 design (section 5). [barrier] is used in
  /// the first attempt only. [guards] false is the control without guards.
  ///
  /// [increment] and [rerunDenied] are possible fixes for the failure of
  /// cases 7 and 8, not part of the design yet:
  /// - [increment] lets the server add 1 instead of writing "old value + 1".
  /// - [rerunDenied] starts the transaction again after "permission denied",
  ///   which the SDK never retries, within the same total of attempts.
  Future<_Result> send(
    LatLng point, {
    _Barrier? barrier,
    bool guards = true,
    bool increment = false,
    bool rerunDenied = false,
  }) async {
    final result = _Result();
    final clock = Stopwatch()..start();
    final report = db.collection('reports').doc();
    final photo = db.collection('photos').doc();
    final newIssue = db.collection('issues').doc();
    Future<void> save() async {
      await db.runTransaction((tx) async {
        result.attempts++;
        Future<DocumentSnapshot<Map<String, dynamic>>> read(
          DocumentReference<Map<String, dynamic>> ref,
        ) {
          result.reads++;
          return tx.get(ref);
        }

        // 1. Already saved by an earlier send?
        if ((await read(report)).exists) return;

        // 2. The guards, BEFORE the query.
        if (guards) {
          for (final cell in _cellsAround(point)) {
            await read(db.collection('mergeGuards').doc('${_type}_$cell'));
          }
        }

        // 3. The nearby query, from the server.
        final found = await Future.wait([
          for (final cell in _cellsInReach(point))
            db
                .collection('issues')
                .where('geohash', isGreaterThanOrEqualTo: cell)
                .where('geohash', isLessThan: '$cell~')
                .get(const GetOptions(source: Source.server)),
        ]);
        for (final part in found) {
          result.reads += max(1, part.size);
        }
        final near = [
          for (final part in found)
            for (final doc in part.docs)
              if (_matches(doc.data(), point)) doc,
        ]..sort((a, b) => _compare(a.data(), b.data(), point));

        if (result.attempts == 1) await barrier?.arrive();

        // 4. Read the chosen issue again, inside the transaction.
        DocumentSnapshot<Map<String, dynamic>>? target;
        for (final candidate in near) {
          final fresh = await read(candidate.reference);
          final data = fresh.data();
          if (data != null && _matches(data, point)) {
            target = fresh;
            break;
          }
        }

        // 5. Was this resident counted already?
        final issue = target?.reference ?? newIssue;
        final reporter = issue.collection('reporters').doc(uid);
        final counted = target != null && (await read(reporter)).exists;
        if (target != null && !counted) {
          final own = await db
              .collection('reports')
              .where('userId', isEqualTo: uid)
              .where('issueId', isEqualTo: issue.id)
              .limit(1)
              .get(const GetOptions(source: Source.server));
          result.reads += max(1, own.size);
          expect(own.size, 0, reason: 'every issue here has reporters');
        }

        // 6. Write everything together.
        final now = FieldValue.serverTimestamp();
        tx.set(photo, {
          'issueId': issue.id,
          'reportId': report.id,
          'takenBy': uid,
          'kind': 'report',
          'takenAt': now,
          'jpeg': Blob(Uint8List(100 * 1024)),
        });
        tx.set(report, {
          'userId': uid,
          'issueId': issue.id,
          'photoId': photo.id,
          'type': _type,
          'description': 'race test',
          'lat': point.latitude,
          'lng': point.longitude,
          'createdAt': now,
        });
        if (!counted) {
          tx.set(reporter, {'reportId': report.id, 'createdAt': now});
        }
        if (target != null) {
          if (!counted) {
            tx.update(issue, {
              'reportersCount': increment
                  ? FieldValue.increment(1)
                  : (target.data()!['reportersCount'] as int) + 1,
            });
          }
        } else {
          tx.set(issue, {
            'type': _type,
            'severity': 3,
            'status': 'received',
            'lat': point.latitude,
            'lng': point.longitude,
            'geohash': encodeGeohash(point.latitude, point.longitude),
            'reportersCount': 1,
            'photoId': photo.id,
            'createdAt': now,
          });
          if (guards) {
            final cell = _cellOf(point);
            tx.set(db.collection('mergeGuards').doc('${_type}_$cell'), {
              'type': _type,
              'geohash7': cell,
              'issueId': issue.id,
              'updatedAt': now,
            });
          }
        }
        result
          ..issueId = issue.id
          ..merged = target != null;
      }, maxAttempts: _maxAttempts - result.attempts);
    }

    while (true) {
      try {
        await save();
      } on FirebaseException catch (e) {
        final denied = e.code == 'permission-denied';
        if (denied && rerunDenied && result.attempts < _maxAttempts) {
          result.denied++;
          continue;
        }
        result.error = e;
      } catch (e) {
        result.error = e;
      }
      break;
    }
    result.milliseconds = clock.elapsedMilliseconds;
    return result;
  }
}

LatLng _pointOf(Map<String, dynamic> issue) =>
    LatLng((issue['lat'] as num).toDouble(), (issue['lng'] as num).toDouble());

bool _matches(Map<String, dynamic> issue, LatLng point) =>
    issue['type'] == _type &&
    ['received', 'planned'].contains(issue['status']) &&
    haversineMeters(_pointOf(issue), point) <= _mergeMeters;

/// The nearest first, then the oldest.
int _compare(Map<String, dynamic> a, Map<String, dynamic> b, LatLng point) {
  final byDistance = haversineMeters(
    _pointOf(a),
    point,
  ).compareTo(haversineMeters(_pointOf(b), point));
  if (byDistance != 0) return byDistance;
  return (a['createdAt'] as Timestamp).compareTo(b['createdAt'] as Timestamp);
}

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
  final cells = {for (final p in points) ..._cellsAround(p)};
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
      'mergeGuards/${_type}_$cell',
    ),
    headers: {'Authorization': 'Bearer owner'},
    body: jsonEncode({
      'fields': {
        'type': {'stringValue': _type},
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
  return _Client(name, db, user.user!.uid);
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

/// Runs [body] [times] times, prints one line of results, then checks that
/// EVERY run stored exactly [expected] and that no client failed.
Future<void> _case(
  String name, {
  required int times,
  required String expected,
  required Future<(List<_Result>, List<LatLng>)> Function(int run) body,
}) async {
  final all = <_Result>[];
  final outcomes = <String, int>{};
  final errors = <String, int>{};
  for (var run = 0; run < times; run++) {
    final (results, points) = await body(run);
    all.addAll(results);
    final stored = await _stored(points);
    outcomes.update(stored, (n) => n + 1, ifAbsent: () => 1);
    for (final result in results) {
      if (result.error != null) {
        errors.update(
          '${result.error}'.replaceAll('\n', ' '),
          (n) => n + 1,
          ifAbsent: () => 1,
        );
      }
    }
  }
  final attempts = <int, int>{};
  for (final r in all) {
    attempts.update(r.attempts, (n) => n + 1, ifAbsent: () => 1);
  }
  debugPrint(
    'RACE | $name | runs=$times | stored=$outcomes | errors=$errors | '
    'attempts=$attempts | reruns=${all.fold(0, (total, r) => total + r.denied)} | ms min/median/max=${_spread(all.map((r) => r.milliseconds))} | '
    'client reads min/median/max=${_spread(all.map((r) => r.reads))}',
    wrapWidth: 100000,
  );
  expect(errors, isEmpty, reason: name);
  expect(outcomes, {expected: times}, reason: name);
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

  const together = '1 issue(s): count=2 reports=2 photos=2 reporters=2';
  const single = 'count=1 reports=1 photos=1 reporters=1';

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

  Future<List<_Result>> race(
    (_Client, LatLng) first,
    (_Client, LatLng) second, {
    bool guards = true,
    bool increment = false,
    bool rerunDenied = false,
  }) {
    final barrier = _Barrier(2);
    Future<_Result> send((_Client, LatLng) one) => one.$1.send(
      one.$2,
      barrier: barrier,
      guards: guards,
      increment: increment,
      rerunDenied: rerunDenied,
    );
    return Future.wait([send(first), send(second)]);
  }

  const limit = Timeout(Duration(minutes: 5));

  testWidgets(
    '6. control: without guards the race makes a duplicate',
    (_) => _case(
      '6 control, no guards',
      times: _repeats,
      expected: '2 issue(s): $single | $single',
      body: (_) async {
        final p = _newPlace();
        return (await race((a, p), (b, p), guards: false), [p]);
      },
    ),
    timeout: limit,
  );

  testWidgets(
    '1. same spot, no guard yet',
    (_) => _case(
      '1 same spot, no guard yet',
      times: _repeats,
      expected: together,
      body: (_) async {
        final p = _newPlace();
        return (await race((a, p), (b, p)), [p]);
      },
    ),
    timeout: limit,
  );

  testWidgets(
    '2. same spot, the guard exists',
    (_) => _case(
      '2 same spot, guard exists',
      times: _repeats,
      expected: together,
      body: (_) async {
        final p = _newPlace();
        await _putGuard(p);
        return (await race((a, p), (b, p)), [p]);
      },
    ),
    timeout: limit,
  );

  testWidgets(
    '3. neighbouring cells, up to 30 m apart',
    (_) => _case(
      '3 neighbouring cells',
      times: _repeats,
      expected: together,
      body: (run) async {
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
      },
    ),
    timeout: limit,
  );

  testWidgets(
    '4. far apart',
    (_) => _case(
      '4 far apart (500 m)',
      times: _repeats,
      expected: '2 issue(s): $single | $single',
      body: (_) async {
        final p = _newPlace();
        final q = _move(p, east: 500);
        final results = await race((a, p), (b, q));
        expect(results.map((r) => r.attempts), [1, 1]);
        return (results, [p, q]);
      },
    ),
    timeout: limit,
  );

  const twiceBySame = '1 issue(s): count=1 reports=2 photos=2 reporters=1';
  testWidgets(
    '5a. the same resident twice, one after the other',
    (_) => _case(
      '5a same resident, in turn',
      times: _repeats,
      expected: twiceBySame,
      body: (_) async {
        final p = _newPlace();
        return ([await a.send(p), await a.send(p)], [p]);
      },
    ),
    timeout: limit,
  );

  testWidgets(
    '5b. the same resident twice, at the same moment',
    (_) => _case(
      '5b same resident, two phones at once',
      times: _repeats,
      expected: twiceBySame,
      body: (_) async {
        final p = _newPlace();
        return (await race((a, p), (a2, p)), [p]);
      },
    ),
    timeout: limit,
  );

  // Not only new issues race: two reports can join the same open issue.
  // The first line is the design as specified, the others are possible fixes.
  for (final (name, increment, rerunDenied) in [
    ('as designed', false, false),
    ('fix A: increment', true, false),
    ('fix B: rerun when denied', false, true),
    ('fixes A + B', true, true),
  ]) {
    testWidgets(
      '7. two residents join an existing issue, $name',
      (_) => _case(
        '7 two join an existing issue, $name',
        times: _repeats,
        expected: '1 issue(s): count=3 reports=3 photos=3 reporters=3',
        body: (_) async {
          final p = _newPlace();
          expect((await c.send(p)).error, isNull);
          return (
            await race(
              (a, p),
              (b, p),
              increment: increment,
              rerunDenied: rerunDenied,
            ),
            [p],
          );
        },
      ),
      timeout: limit,
    );

    testWidgets(
      '8. one resident joins on two phones, $name',
      (_) => _case(
        '8 same resident joins on two phones, $name',
        times: _repeats,
        expected: '1 issue(s): count=2 reports=3 photos=3 reporters=2',
        body: (_) async {
          final p = _newPlace();
          expect((await c.send(p)).error, isNull);
          return (
            await race(
              (a, p),
              (a2, p),
              increment: increment,
              rerunDenied: rerunDenied,
            ),
            [p],
          );
        },
      ),
      timeout: limit,
    );
  }
}
