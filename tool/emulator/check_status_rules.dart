// Checks the "planned" rule of SF-17 (FR-68) on the LOCAL emulators, signed
// in as the seeded users. Run it after seed.dart:
//
//   dart run tool/emulator/check_status_rules.dart
//
// It creates its own issues as administrator and deletes them at the end.
// It checks that every refused write also left the issue as it was.

import 'dart:io';

import 'emulator_api.dart';
import 'seed_data.dart';

Future<void> main() async {
  try {
    await requireEmulator();
  } on StateError catch (e) {
    stderr.writeln(e.message);
    exit(1);
  }

  final resident = await signIn(seedResident.email, seedPassword);
  final crew = await signIn(seedCrew.email, seedPassword);
  final manager = await signIn(seedManager.email, seedPassword);

  final documents = buildSeedDocuments(DateTime.now());
  Map<String, Object?> seeded(String path) => {
    ...documents.firstWhere((document) => document.path == path).data,
  };

  final run = 'status-${DateTime.now().millisecondsSinceEpoch}';
  final created = <String>[];
  var checks = 0;
  var failures = 0;

  /// A new issue with [status], written past the rules.
  Future<String> issue(String status) async {
    final id = '$run-${created.length}';
    await commit([
      setWrite('issues/$id', {
        ...seeded('issues/seed-dup-base'),
        'status': status,
        'isUrgent': false,
        if (status == 'fixed') 'closedAt': DateTime.now(),
        if (status == 'fixed') 'verificationResult': 'not_verified',
      }),
    ], adminToken);
    created.add('issues/$id');
    return id;
  }

  Future<String> statusOf(String id) async {
    final document = await getDocument('issues/$id', adminToken) as Map;
    final fields = document['fields'] as Map;
    return (fields['status'] as Map)['stringValue'] as String;
  }

  /// Sends [writes] for a new issue that starts as [from], and compares the
  /// answer and the status that is saved afterwards.
  Future<void> check(
    String name, {
    required String from,
    required List<Map<String, Object?>> Function(String id) writes,
    required String? token,
    required String? becomes,
  }) async {
    checks++;
    final id = await issue(from);
    var answer = 'allowed';
    try {
      await commit(writes(id), token);
    } on EmulatorException catch (e) {
      answer = e.isPermissionDenied ? 'denied' : 'unexpected error $e';
    }
    final after = await statusOf(id);
    final ok =
        answer == (becomes == null ? 'denied' : 'allowed') &&
        after == (becomes ?? from);
    if (!ok) failures++;
    stdout.writeln('${ok ? 'ok  ' : 'FAIL'}  $name: $answer, now "$after"');
  }

  List<Map<String, Object?>> Function(String) set(
    String? status, [
    Map<String, Object?> more = const {},
  ]) =>
      (id) => [
        updateWrite('issues/$id', {'status': ?status, ...more}),
      ];

  /// The batch of SF-5: "after" photo, issue and closure.
  List<Map<String, Object?>> Function(String) close(
    String uid, {
    bool withClosure = true,
  }) => (id) {
    created.addAll(['photos/$id-after', 'issueClosures/$id']);
    return [
      setWrite(
        'photos/$id-after',
        {
          ...seeded('photos/seed-dup-base-photo')..remove('takenAt'),
          'issueId': id,
          'takenBy': uid,
          'kind': 'after',
        },
        serverTimes: ['takenAt'],
      ),
      {
        ...updateWrite('issues/$id', {
          'status': 'fixed',
          'verificationResult': 'not_verified',
        }),
        'updateTransforms': [
          {'fieldPath': 'closedAt', 'setToServerValue': 'REQUEST_TIME'},
        ],
      },
      if (withClosure)
        setWrite(
          'issueClosures/$id',
          {'issueId': id, 'closedBy': uid},
          serverTimes: ['closedAt'],
        ),
    ];
  };

  stdout.writeln('The manager:');
  await check(
    'received -> planned',
    from: 'received',
    writes: set('planned'),
    token: manager,
    becomes: 'planned',
  );
  await check(
    'planned -> received',
    from: 'planned',
    writes: set('received'),
    token: manager,
    becomes: 'received',
  );
  // A second tap, or a second manager: nothing changes and nothing fails.
  await check(
    'planned -> planned (already done)',
    from: 'planned',
    writes: set('planned'),
    token: manager,
    becomes: 'planned',
  );
  await check(
    'received -> received (already done)',
    from: 'received',
    writes: set('received'),
    token: manager,
    becomes: 'received',
  );

  stdout.writeln('Not the manager:');
  for (final (name, token) in [
    ('resident', resident),
    ('crew', crew),
    ('not signed in', null),
  ]) {
    await check(
      '$name: received -> planned',
      from: 'received',
      writes: set('planned'),
      token: token,
      becomes: null,
    );
    await check(
      '$name: planned -> received',
      from: 'planned',
      writes: set('received'),
      token: token,
      becomes: null,
    );
  }

  stdout.writeln('The manager, together with another field:');
  for (final (name, more) in <(String, Map<String, Object?>)>[
    ('isUrgent', {'isUrgent': true}),
    ('severity', {'severity': 5}),
    ('reportersCount', {'reportersCount': 2}),
    ('closedAt', {'closedAt': DateTime.now()}),
    ('a new field', {'plannedBy': seedManager.uid}),
  ]) {
    await check(
      'planned and $name',
      from: 'received',
      writes: set('planned', more),
      token: manager,
      becomes: null,
    );
  }

  stdout.writeln('To and from "fixed":');
  for (final from in ['received', 'planned']) {
    await check(
      'manager: $from -> fixed, only the status',
      from: from,
      writes: set('fixed'),
      token: manager,
      becomes: null,
    );
  }
  for (final (name, uid, token) in [
    ('manager', seedManager.uid, manager),
    ('crew', seedCrew.uid, crew),
  ]) {
    await check(
      '$name: planned -> fixed without a closure',
      from: 'planned',
      writes: close(uid, withClosure: false),
      token: token,
      becomes: null,
    );
    await check(
      '$name closes a planned issue (SF-5)',
      from: 'planned',
      writes: close(uid),
      token: token,
      becomes: 'fixed',
    );
  }
  for (final to in ['received', 'planned']) {
    await check(
      'manager: fixed -> $to',
      from: 'fixed',
      writes: set(to),
      token: manager,
      becomes: null,
    );
  }
  await check(
    'manager: an unknown status',
    from: 'received',
    writes: set('done'),
    token: manager,
    becomes: null,
  );

  await commit([for (final path in created) deleteWrite(path)], adminToken);
  stdout.writeln(
    failures == 0
        ? 'All $checks checks passed.'
        : '$failures of $checks failed.',
  );
  exit(failures == 0 ? 0 : 1);
}
