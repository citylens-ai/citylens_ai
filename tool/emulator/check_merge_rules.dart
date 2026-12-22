// Checks what the SF-9 rules (section 7 of the SF-9 document) must allow and
// block, on the LOCAL emulators, signed in as residents:
//
//   dart run tool/emulator/check_merge_rules.dart [rules file]
//
// It DELETES all data of the demo project, loads the rules (by default the
// test-only merge_race.rules; pass firestore.rules to check the final ones),
// and at the end deletes its data and loads firestore.rules again.

import 'dart:io';
import 'dart:typed_data';

import 'package:citylens_ai/features/report/geohash.dart';

import 'emulator_api.dart';
import 'seed_data.dart';

const double _lat = 32.71, _lng = 35.56;
const double _metre = 1 / 111194.93; // in degrees of latitude

typedef _Data = Map<String, Object?>;

_Data _issue({
  String type = 'pothole',
  String status = 'received',
  int count = 1,
  required String photoId,
}) => {
  'type': type,
  'severity': 3,
  'status': status,
  'lat': _lat,
  'lng': _lng,
  'geohash': encodeGeohash(_lat, _lng),
  'priorityScore': 32,
  'reportersCount': count,
  'isUrgent': false,
  'descriptionHe': '',
  'descriptionAr': '',
  'photoId': photoId,
  'classificationPending': false,
  'nearSensitivePlace': 0,
  'rainTomorrow': 0,
};

Future<void> main(List<String> arguments) async {
  await requireEmulator();
  await resetEmulator();
  await loadRules(arguments.firstOrNull ?? 'tool/emulator/merge_race.rules');
  try {
    exitCode = await _check() ? 0 : 1;
  } finally {
    await loadRules('firestore.rules');
    await resetEmulator();
  }
}

Future<bool> _check() async {
  var checks = 0, failures = 0;
  Future<void> expect(
    String name,
    bool allowed,
    Future<Object?> Function() action,
  ) async {
    checks++;
    String outcome;
    var ok = false;
    try {
      await action();
      outcome = 'allowed';
      ok = allowed;
    } on EmulatorException catch (e) {
      // Only a real "permission denied" counts, not any other error.
      outcome = e.isPermissionDenied ? 'blocked' : '$e';
      ok = !allowed && e.isPermissionDenied;
    }
    if (!ok) failures++;
    stdout.writeln('${ok ? 'ok  ' : 'FAIL'}  $outcome: $name');
  }

  for (final user in seedUsers) {
    await createAccount(
      uid: user.uid,
      email: user.email,
      password: seedPassword,
    );
    await commit([
      setWrite('users/${user.uid}', {'email': user.email, 'role': user.role}),
    ], adminToken);
  }
  final a = seedResident.uid, b = seedResident2.uid;
  final tokenA = await signIn(seedResident.email, seedPassword);
  final tokenB = await signIn(seedResident2.email, seedPassword);
  final crew = await signIn(seedCrew.email, seedPassword);
  final manager = await signIn(seedManager.email, seedPassword);

  var next = 0;
  final now = DateTime.now().toUtc();

  /// An issue that resident A reported. [record] false: from Sprint 01.
  Future<String> existing({
    String type = 'pothole',
    String status = 'received',
    bool record = true,
  }) async {
    final id = 'issue${next++}';
    await commit([
      setWrite('issues/$id', {
        ..._issue(type: type, status: status, photoId: '$id-p'),
        'createdAt': now,
      }),
      setWrite('photos/$id-p', {
        'issueId': id,
        'takenBy': a,
        'kind': 'report',
        'takenAt': now,
        'jpeg': Uint8List(10),
      }),
      setWrite('reports/$id-r', {
        'userId': a,
        'issueId': id,
        'photoId': '$id-p',
        'type': type,
        'description': '',
        'createdAt': now,
      }),
      if (record)
        setWrite('issues/$id/reporters/$a', {
          'reportId': '$id-r',
          'createdAt': now,
        }),
    ], adminToken);
    return id;
  }

  Map<String, Object?> photo(
    String issueId,
    String id,
    String uid, {
    String? reportId,
    int bytes = 10,
  }) => setWrite(
    'photos/$id-p',
    {
      'issueId': issueId,
      'takenBy': uid,
      'kind': 'report',
      'jpeg': Uint8List(bytes),
      'reportId': ?reportId,
    },
    serverTimes: ['takenAt'],
  );

  Map<String, Object?> report(
    String issueId,
    String id,
    String uid, {
    String type = 'pothole',
    double north = 5,
    bool place = true,
  }) => setWrite(
    'reports/$id',
    {
      'userId': uid,
      'issueId': issueId,
      'photoId': '$id-p',
      'type': type,
      'description': '',
      if (place) 'lat': _lat + north * _metre,
      if (place) 'lng': _lng,
    },
    serverTimes: ['createdAt'],
  );

  Map<String, Object?> record(String issueId, String reportId, String uid) =>
      setWrite(
        'issues/$issueId/reporters/$uid',
        {'reportId': reportId},
        serverTimes: ['createdAt'],
      );

  Map<String, Object?> count(String issueId, int value) =>
      updateWrite('issues/$issueId', {'reportersCount': value});

  /// What the app writes when [uid] joins [issueId] and is counted.
  List<Map<String, Object?>> join(
    String issueId, {
    String? uid,
    String type = 'pothole',
    double north = 5,
    bool place = true,
  }) {
    final id = 'report${next++}', by = uid ?? b;
    return [
      photo(issueId, id, by, reportId: id),
      report(issueId, id, by, type: type, north: north, place: place),
      record(issueId, id, by),
      count(issueId, 2),
    ];
  }

  Map<String, Object?> guard(String issueId, {String? cell, String? type}) {
    final geohash7 = cell ?? encodeGeohash(_lat, _lng, precision: 7);
    return setWrite(
      'mergeGuards/${type ?? 'pothole'}_$geohash7',
      {'type': type ?? 'pothole', 'geohash7': geohash7, 'issueId': issueId},
      serverTimes: ['updatedAt'],
    );
  }

  /// What the app writes for a new issue. [old]: the Sprint 01 app.
  List<Map<String, Object?>> create(
    String id, {
    String type = 'pothole',
    bool old = false,
    int reporters = 1,
  }) => [
    photo(id, '$id-r', b, reportId: old ? null : '$id-r'),
    report(id, '$id-r', b, type: type, place: !old, north: 0),
    setWrite(
      'issues/$id',
      _issue(type: type, count: reporters, photoId: '$id-r-p'),
      serverTimes: ['createdAt'],
    ),
    if (!old) record(id, '$id-r', b),
    if (!old && type != 'other') guard(id),
  ];

  stdout.writeln('--- must be allowed');
  await expect('new issue with reporter record and guard', true, () {
    return commit(create('new${next++}'), tokenB);
  });
  await expect('new issue updates an existing guard', true, () {
    return commit(create('new${next++}'), tokenB);
  });
  await expect('new issue of type "other", without a guard', true, () {
    return commit(create('new${next++}', type: 'other'), tokenB);
  });
  await expect('new issue from the Sprint 01 app', true, () {
    return commit(create('new${next++}', old: true), tokenB);
  });
  final received = await existing();
  await expect('join a received issue', true, () {
    return commit(join(received), tokenB);
  });
  final planned = await existing(status: 'planned');
  await expect('join a planned issue, 29.9 m away', true, () {
    return commit(join(planned, north: 29.9), tokenB);
  });
  final sprint1 = await existing(record: false);
  await expect('another resident joins a Sprint 01 issue', true, () {
    return commit(join(sprint1), tokenB);
  });
  await expect('the same resident again: photo and report only', true, () {
    return commit([
      photo(received, 'again', b, reportId: 'again'),
      report(received, 'again', b),
    ], tokenB);
  });
  final legacy = await existing(record: false);
  await expect('Sprint 01 reporter again: record of the old report', true, () {
    return commit([
      photo(legacy, 'legacy', a, reportId: 'legacy'),
      report(legacy, 'legacy', a),
      record(legacy, '$legacy-r', a),
    ], tokenA);
  });
  await expect('read my own reporter record', true, () {
    return getDocument('issues/$received/reporters/$b', tokenB);
  });
  await expect('read one guard', true, () {
    final cell = encodeGeohash(_lat, _lng, precision: 7);
    return getDocument('mergeGuards/pothole_$cell', tokenB);
  });

  stdout.writeln('--- must be blocked: the count');
  final open = await existing();
  await expect('+ 2', false, () {
    return commit([...join(open).take(3), count(open, 3)], tokenB);
  });
  await expect('- 1', false, () {
    return commit([...join(open).take(3), count(open, 0)], tokenB);
  });
  await expect('+ 1 without a reporter record', false, () {
    final writes = join(open);
    return commit([writes[0], writes[1], writes[3]], tokenB);
  });
  await expect('+ 1 alone', false, () => commit([count(open, 2)], tokenB));
  await expect('+ 1 a second time by the same resident', false, () {
    return commit([
      photo(received, 'twice', b, reportId: 'twice'),
      report(received, 'twice', b),
      count(received, 3),
    ], tokenB);
  });
  final legacy2 = await existing(record: false);
  await expect('+ 1 by the first reporter of a Sprint 01 issue', false, () {
    return commit(join(legacy2, uid: a), tokenA);
  });
  await expect('+ 1 with a report that already existed', false, () {
    return commit([
      record(legacy2, '$legacy2-r', a),
      count(legacy2, 2),
    ], tokenA);
  });
  for (final (field, value) in [
    ('status', 'planned'),
    ('severity', 5),
    ('isUrgent', true),
    ('priorityScore', 99),
    ('lat', 32.0),
    ('photoId', 'x'),
  ]) {
    await expect('join that also changes "$field"', false, () {
      return commit([
        ...join(open).take(3),
        updateWrite('issues/$open', {'reportersCount': 2, field: value}),
      ], tokenB);
    });
  }

  stdout.writeln('--- must be blocked: the report');
  final fixed = await existing(status: 'fixed');
  await expect('join a fixed issue', false, () {
    return commit(join(fixed), tokenB);
  });
  await expect('join an issue of another type', false, () {
    return commit(join(open, type: 'waste'), tokenB);
  });
  final other = await existing(type: 'other');
  await expect('join an "other" issue', false, () {
    return commit(join(other, type: 'other'), tokenB);
  });
  await expect('join from 31 m away', false, () {
    return commit(join(open, north: 31), tokenB);
  });
  await expect('join without a place', false, () {
    return commit(join(open, place: false), tokenB);
  });
  await expect('join in the name of another resident', false, () {
    return commit(join(open, uid: 'someone-else'), tokenB);
  });
  await expect('report on an issue without being counted', false, () {
    return commit(join(open).take(2).toList(), tokenB);
  });
  await expect('change a saved report (a second send)', false, () {
    return commit([report(received, 'again', b)], tokenB);
  });
  await expect('photo without a report', false, () {
    return commit([photo(open, 'alone', b, reportId: 'alone')], tokenB);
  });
  await expect('photo for the report of another resident', false, () {
    return commit([photo(open, 'x', b, reportId: '$open-r')], tokenB);
  });
  await expect('photo of 900 KB', false, () {
    final writes = join(open);
    final id = 'report${next - 1}';
    return commit([
      photo(open, id, b, reportId: id, bytes: 900 * 1024),
      ...writes.skip(1),
    ], tokenB);
  });
  await expect('new issue with 2 reporters', false, () {
    return commit(create('new${next++}', reporters: 2), tokenB);
  });

  stdout.writeln('--- must be blocked: reporter records and guards');
  await expect('record without + 1', false, () {
    return commit(join(open).take(3).toList(), tokenB);
  });
  await expect('record for another resident', false, () {
    final writes = join(open);
    return commit([
      writes[0],
      writes[1],
      record(open, 'report${next - 1}', 'someone-else'),
      writes[3],
    ], tokenB);
  });
  await expect('record with the report of another resident', false, () {
    return commit([record(open, '$open-r', b)], tokenB);
  });
  await expect('change my record', false, () {
    return commit([record(received, 'again', b)], tokenB);
  });
  await expect('delete my record', false, () {
    return commit([deleteWrite('issues/$received/reporters/$b')], tokenB);
  });
  for (final (who, token) in [
    ('another resident', tokenB),
    ('crew', crew),
    ('manager', manager),
  ]) {
    await expect('$who reads the record of a resident', false, () {
      return getDocument('issues/$received/reporters/$a', token);
    });
    await expect('$who lists the reporters', false, () {
      return getDocument('issues/$received/reporters', token);
    });
  }
  await expect('guard without a new issue', false, () {
    return commit([guard(open)], tokenB);
  });
  await expect('guard of another cell', false, () {
    final id = 'new${next++}';
    return commit([...create(id).take(4), guard(id, cell: 'svc0000')], tokenB);
  });
  await expect('guard of another type', false, () {
    final id = 'new${next++}';
    return commit([...create(id).take(4), guard(id, type: 'waste')], tokenB);
  });
  await expect('list the guards', false, () {
    return getDocument('mergeGuards', tokenB);
  });
  await expect('delete a guard', false, () {
    final cell = encodeGeohash(_lat, _lng, precision: 7);
    return commit([deleteWrite('mergeGuards/pothole_$cell')], tokenB);
  });
  await expect('read a guard without signing in', false, () {
    final cell = encodeGeohash(_lat, _lng, precision: 7);
    return getDocument('mergeGuards/pothole_$cell', null);
  });

  stdout.writeln('${checks - failures} of $checks checks passed.');
  return failures == 0;
}
