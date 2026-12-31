// Checks the rules of SF-19 (FR-31: a resident edits a sent report) on the
// LOCAL emulators, signed in as residents. Run it after seed.dart:
//
//   dart run tool/emulator/check_edit_rules.dart
//
// It creates its own documents as administrator and deletes them at the end.
// It checks that every refused write also left the documents as they were.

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

  final a = seedResident.uid, b = seedResident2.uid;
  final tokenA = await signIn(seedResident.email, seedPassword);
  final tokenB = await signIn(seedResident2.email, seedPassword);
  final crew = await signIn(seedCrew.email, seedPassword);
  final manager = await signIn(seedManager.email, seedPassword);

  final issueFields = buildSeedDocuments(DateTime.now())
      .firstWhere((document) => document.path == 'issues/seed-dup-base')
      .data;
  final run = 'edit-${DateTime.now().millisecondsSinceEpoch}';
  final created = <String>[];
  var next = 0, checks = 0, failures = 0;

  /// The report [id]-r of resident A opened issue [id]. With [joined], the
  /// report [id]-j of resident B joined it.
  Future<String> issue({
    String status = 'received',
    bool joined = false,
    bool record = true,
    bool again = false,
  }) async {
    final id = '$run-${next++}';
    Map<String, Object?> report(String name, String uid) =>
        setWrite('reports/$id-$name', {
          'userId': uid,
          'issueId': id,
          'photoId': '$id-$name-p',
          'type': 'pothole',
          'description': 'before',
          'createdAt': DateTime.now(),
          'lat': 32.71,
          'lng': 35.56,
        });
    Map<String, Object?> recordOf(String name, String uid) => setWrite(
      'issues/$id/reporters/$uid',
      {'reportId': '$id-$name', 'createdAt': DateTime.now()},
    );
    await commit([
      setWrite('issues/$id', {
        ...issueFields,
        'type': 'pothole',
        'status': status,
        'isUrgent': false,
        'photoId': '$id-r-p',
        'reportersCount': joined ? 2 : 1,
      }),
      report('r', a),
      if (record) recordOf('r', a),
      if (joined) ...[report('j', b), recordOf('j', b)],
      if (again) report('again', a), // a second report of the same resident
    ], adminToken);
    created.addAll([
      'issues/$id/reporters/$a',
      'issues/$id/reporters/$b',
      'reports/$id-r',
      'reports/$id-j',
      'reports/$id-again',
      'issues/$id',
    ]);
    return id;
  }

  Future<String> state(String id) async {
    Future<String> read(String path) async {
      try {
        final document = await getDocument(path, adminToken) as Map;
        return '${document['fields']}';
      } on EmulatorException {
        return 'missing';
      }
    }

    return [
      for (final path in [
        'issues/$id',
        'reports/$id-r',
        'reports/$id-j',
        'reports/$id-again',
      ])
        await read(path),
    ].join();
  }

  Future<void> check(
    String name,
    bool allowed, {
    Future<String>? on,
    String? token,
    required List<Map<String, Object?>> Function(String id) writes,
  }) async {
    checks++;
    final id = await (on ?? issue());
    final before = await state(id);
    var answer = 'allowed';
    try {
      await commit(writes(id), token ?? tokenA);
    } on EmulatorException catch (e) {
      answer = e.isPermissionDenied ? 'denied' : 'unexpected error $e';
    }
    final changed = await state(id) != before;
    final ok = answer == (allowed ? 'allowed' : 'denied') && changed == allowed;
    if (!ok) failures++;
    stdout.writeln('${ok ? 'ok  ' : 'FAIL'}  $answer: $name');
  }

  Map<String, Object?> report(String id, Map<String, Object?> data) =>
      updateWrite('reports/$id', data);
  Map<String, Object?> type(String id, String value) =>
      updateWrite('issues/$id', {'type': value});
  List<Map<String, Object?>> bothTypes(String id) => [
    type(id, 'waste'),
    report('$id-r', {'type': 'waste', 'description': 'after'}),
  ];

  stdout.writeln('--- must be allowed');
  await check(
    'the text of my report',
    true,
    writes: (id) => [
      report('$id-r', {'description': 'a' * 120}),
    ],
  );
  await check('the type and the text, with the issue', true, writes: bothTypes);
  await check(
    'the text, after somebody joined',
    true,
    on: issue(joined: true),
    writes: (id) => [
      report('$id-r', {'description': 'after'}),
    ],
  );
  await check(
    'the text of a report that joined',
    true,
    on: issue(joined: true),
    token: tokenB,
    writes: (id) => [
      report('$id-j', {'description': 'after'}),
    ],
  );
  await check(
    'the text of a Sprint 01 report (no record)',
    true,
    on: issue(record: false),
    writes: (id) => [
      report('$id-r', {'description': 'after'}),
    ],
  );
  await check(
    'to "other"',
    true,
    writes: (id) => [
      type(id, 'other'),
      report('$id-r', {'type': 'other', 'description': 'after'}),
    ],
  );

  stdout.writeln('--- must be denied');
  for (final (name, token) in [
    ('another resident', tokenB),
    ('crew', crew),
    ('manager', manager),
  ]) {
    await check(
      '$name changes my text',
      false,
      token: token,
      writes: (id) => [
        report('$id-r', {'description': 'x'}),
      ],
    );
    await check(
      '$name changes my type and the issue',
      false,
      token: token,
      writes: bothTypes,
    );
  }
  for (final status in ['planned', 'fixed']) {
    await check(
      'the text while "$status"',
      false,
      on: issue(status: status),
      writes: (id) => [
        report('$id-r', {'description': 'x'}),
      ],
    );
    await check(
      'the type while "$status"',
      false,
      on: issue(status: status),
      writes: bothTypes,
    );
  }
  await check(
    'the type after somebody joined',
    false,
    on: issue(joined: true),
    writes: bothTypes,
  );
  await check(
    'the type of a Sprint 01 issue (no record)',
    false,
    on: issue(record: false),
    writes: bothTypes,
  );
  await check(
    'the type of the report only',
    false,
    writes: (id) => [
      report('$id-r', {'type': 'waste'}),
    ],
  );
  await check(
    'the type of the issue only',
    false,
    writes: (id) => [type(id, 'waste')],
  );
  await check(
    'two different types',
    false,
    writes: (id) => [
      type(id, 'waste'),
      report('$id-r', {'type': 'other'}),
    ],
  );
  await check(
    'the issue, through my second report on it',
    false,
    on: issue(again: true),
    writes: (id) => [
      type(id, 'waste'),
      report('$id-again', {'type': 'waste'}),
    ],
  );
  await check(
    'a type that does not exist',
    false,
    writes: (id) => [
      type(id, 'x'),
      report('$id-r', {'type': 'x'}),
    ],
  );
  await check(
    '121 characters',
    false,
    writes: (id) => [
      report('$id-r', {'description': 'a' * 121}),
    ],
  );
  for (final (field, value) in [
    ('photoId', 'x'),
    ('issueId', 'x'),
    ('userId', b),
    ('lat', 32.0),
    ('createdAt', DateTime.now()),
    ('extraPhotoIds', ['x']),
  ]) {
    await check(
      'also "$field" of the report',
      false,
      writes: (id) => [
        report('$id-r', {'description': 'after', field: value}),
      ],
    );
  }
  for (final (field, value) in [
    ('severity', 5),
    ('isUrgent', true),
    ('reportersCount', 2),
    ('status', 'planned'),
    ('descriptionHe', 'x'),
  ]) {
    await check(
      'also "$field" of the issue',
      false,
      writes: (id) => [
        updateWrite('issues/$id', {'type': 'waste', field: value}),
        report('$id-r', {'type': 'waste'}),
      ],
    );
  }
  await check(
    'deleting my report',
    false,
    writes: (id) => [deleteWrite('reports/$id-r')],
  );

  await commit([for (final path in created) deleteWrite(path)], adminToken);
  stdout.writeln('${checks - failures} of $checks checks passed.');
  exit(failures == 0 ? 0 : 1);
}
