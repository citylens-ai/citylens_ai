// Checks the rules of SF-22 (the village map: "I see it too" and the photos
// before and after) on the LOCAL emulators. Run it after seed.dart:
//
//   dart run tool/emulator/check_village_map_rules.dart
//
// It creates its own documents as administrator and deletes them at the end.
// It checks that every refused write also left the documents as they were.

import 'dart:io';
import 'dart:typed_data';

import 'emulator_api.dart';
import 'seed_data.dart';

typedef _Write = Map<String, Object?>;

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

  final issueFields = buildSeedDocuments(DateTime.now())
      .firstWhere((document) => document.path == 'issues/seed-dup-base')
      .data;
  final run = 'map-${DateTime.now().millisecondsSinceEpoch}';
  final now = DateTime.now().toUtc();
  final today = DateTime.utc(now.year, now.month, now.day);
  final created = <String>{};
  var next = 0, checks = 0, failures = 0;

  _Write photo(String id, String issueId, String by, String kind) =>
      setWrite('photos/$id', {
        'issueId': issueId,
        'takenBy': by,
        'kind': kind,
        'takenAt': DateTime.now(),
        'jpeg': Uint8List(10),
      });

  /// An issue that resident A opened, with the photos <id>-main, <id>-extra
  /// (another photo of the report) and, when it is fixed, <id>-after.
  Future<String> issue({
    String status = 'received',
    String type = 'pothole',
    Duration fixedAgo = Duration.zero,
    bool hasRecord = true,
  }) async {
    final id = '$run-${next++}';
    final fixed = status == 'fixed';
    await commit([
      setWrite('issues/$id', {
        ...issueFields,
        'type': type,
        'status': status,
        'photoId': '$id-main',
        'reportersCount': 1,
        if (fixed) 'closedAt': DateTime.now().subtract(fixedAgo),
      }),
      photo('$id-main', id, a, 'report'),
      photo('$id-extra', id, a, 'report'),
      if (fixed) photo('$id-after', id, seedCrew.uid, 'after'),
      if (hasRecord)
        setWrite('issues/$id/reporters/$a', {
          'reportId': '$id-r',
          'createdAt': DateTime.now(),
        }),
    ], adminToken);
    created.addAll([
      'issues/$id/reporters/$a',
      'issues/$id/reporters/$b',
      'users/$a/seenIssues/$id',
      'users/$b/seenIssues/$id',
      'photos/$id-main',
      'photos/$id-extra',
      'photos/$id-after',
      'issues/$id',
    ]);
    return id;
  }

  Future<String> state(String id) async {
    final parts = <String>[];
    for (final path in [
      'issues/$id',
      for (final uid in [a, b]) ...[
        'issues/$id/reporters/$uid',
        'users/$uid/seenIssues/$id',
      ],
    ]) {
      try {
        parts.add('${(await getDocument(path, adminToken) as Map)['fields']}');
      } on EmulatorException {
        parts.add('missing');
      }
    }
    return parts.join('\n');
  }

  void result(String name, bool allowed, String answer, {bool? changed}) {
    checks++;
    final ok =
        answer == (allowed ? 'allowed' : 'denied') &&
        (changed == null || changed == allowed);
    if (!ok) failures++;
    stdout.writeln('${ok ? 'ok  ' : 'FAIL'}  $answer: $name');
  }

  Future<String> answerOf(Future<void> Function() action) async {
    try {
      await action();
      return 'allowed';
    } on EmulatorException catch (e) {
      return e.isPermissionDenied ? 'denied' : 'unexpected error $e';
    }
  }

  Future<void> check(
    String name,
    bool allowed, {
    Future<String>? on,
    String? token,
    bool signedIn = true,
    required List<_Write> Function(String id) writes,
  }) async {
    final id = await (on ?? issue());
    final before = await state(id);
    final answer = await answerOf(
      () => commit(writes(id), signedIn ? token ?? tokenB : null),
    );
    result(name, allowed, answer, changed: await state(id) != before);
  }

  _Write count(String id, int value) =>
      updateWrite('issues/$id', {'reportersCount': value});
  _Write record(String id, String uid, [Map<String, Object?>? data]) =>
      setWrite('issues/$id/reporters/$uid', data ?? {'seen': true});
  _Write entry(String id, String uid, [Map<String, Object?>? data]) =>
      setWrite('users/$uid/seenIssues/$id', data ?? {'day': today});
  List<_Write> seen(String id, String uid, {int value = 2}) => [
    count(id, value),
    record(id, uid),
    entry(id, uid),
  ];

  stdout.writeln('--- "I see it too": must be allowed');
  await check('an open issue', true, writes: (id) => seen(id, b));
  await check(
    'a planned issue',
    true,
    on: issue(status: 'planned'),
    writes: (id) => seen(id, b),
  );
  await check(
    'an issue of the type "other"',
    true,
    on: issue(type: 'other'),
    writes: (id) => seen(id, b),
  );
  for (final days in [-1, 1]) {
    await check(
      'a phone whose day is $days from UTC',
      true,
      writes: (id) => [
        count(id, 2),
        record(id, b),
        entry(id, b, {'day': today.add(Duration(days: days))}),
      ],
    );
  }

  stdout.writeln('--- "I see it too": must be denied');
  await check(
    'nobody is signed in',
    false,
    signedIn: false,
    writes: (id) => seen(id, b),
  );
  await check(
    'my own issue',
    false,
    token: tokenA,
    writes: (id) => seen(id, a),
  );
  await check(
    'my own Sprint 01 issue, without a record',
    false,
    on: issue(hasRecord: false),
    token: tokenA,
    writes: (id) => seen(id, a),
  );
  await check(
    'a fixed issue',
    false,
    on: issue(status: 'fixed'),
    writes: (id) => seen(id, b),
  );
  await check('+ 2', false, writes: (id) => seen(id, b, value: 3));
  await check('+ 0', false, writes: (id) => seen(id, b, value: 1));
  await check('- 1', false, writes: (id) => seen(id, b, value: 0));
  await check('the count alone', false, writes: (id) => [count(id, 2)]);
  await check(
    'without my list',
    false,
    writes: (id) => [count(id, 2), record(id, b)],
  );
  await check(
    'without the record',
    false,
    writes: (id) => [count(id, 2), entry(id, b)],
  );
  await check('the record alone', false, writes: (id) => [record(id, b)]);
  await check('the list alone', false, writes: (id) => [entry(id, b)]);
  await check(
    'the record and the list, without + 1',
    false,
    writes: (id) => [record(id, b), entry(id, b)],
  );
  await check(
    'in the name of another resident',
    false,
    on: issue(hasRecord: false),
    writes: (id) => seen(id, a),
  );
  await check(
    'the record with another field',
    false,
    writes: (id) => [
      count(id, 2),
      record(id, b, {'seen': true, 'name': 'x'}),
      entry(id, b),
    ],
  );
  await check(
    'the record with seen: false',
    false,
    writes: (id) => [
      count(id, 2),
      record(id, b, {'seen': false}),
      entry(id, b),
    ],
  );
  for (final (name, data) in <(String, Map<String, Object?>)>[
    ('with the exact time', {'day': now.add(const Duration(seconds: 1))}),
    ('two days ago', {'day': today.subtract(const Duration(days: 2))}),
    ('with another field', {'day': today, 'note': 'x'}),
    ('without a day', {}),
  ]) {
    await check(
      'my list $name',
      false,
      writes: (id) => [count(id, 2), record(id, b), entry(id, b, data)],
    );
  }
  for (final (field, value) in [
    ('status', 'planned'),
    ('isUrgent', true),
    ('severity', 5),
  ]) {
    await check(
      'also "$field" of the issue',
      false,
      writes: (id) => [
        updateWrite('issues/$id', {'reportersCount': 2, field: value}),
        record(id, b),
        entry(id, b),
      ],
    );
  }

  // After the first tap.
  final once = await issue();
  await commit(seen(once, b), tokenB);
  for (final (name, writes) in [
    ('a second time', seen(once, b, value: 3)),
    (
      'taking it back',
      [
        count(once, 1),
        deleteWrite('issues/$once/reporters/$b'),
        deleteWrite('users/$b/seenIssues/$once'),
      ],
    ),
    (
      'changing my list',
      [
        updateWrite('users/$b/seenIssues/$once', {
          'day': today.subtract(const Duration(days: 1)),
        }),
      ],
    ),
  ]) {
    await check(name, false, on: Future.value(once), writes: (_) => writes);
  }

  stdout.writeln('--- two residents at the same moment');
  final race = await issue(hasRecord: false);
  // Opened by the crew here, so that A and B are both allowed.
  await commit([photo('$race-main', race, seedCrew.uid, 'report')], adminToken);
  final answers = await Future.wait([
    answerOf(() => commit(seen(race, a), tokenA)),
    answerOf(() => commit(seen(race, b), tokenB)),
  ]);
  final total =
      ((await getDocument('issues/$race', adminToken) as Map)['fields']
          as Map)['reportersCount'];
  final allowed = answers.where((answer) => answer == 'allowed').length;
  result(
    'exactly one of them writes "2", the other must read again',
    true,
    allowed == 1 && '$total' == '{integerValue: 2}'
        ? 'allowed'
        : '$answers, count $total',
  );

  stdout.writeln('--- reading');
  Future<void> read(String name, bool allowed, String path, String? token) =>
      answerOf(() => getDocument(path, token))
          .then((answer) => result(name, allowed, answer));
  await read('my list entry', true, 'users/$b/seenIssues/$once', tokenB);
  await read('my record', true, 'issues/$once/reporters/$b', tokenB);
  await read(
    'the entry of another resident',
    false,
    'users/$b/seenIssues/$once',
    tokenA,
  );
  await read('a manager or crew', false, 'users/$b/seenIssues/$once', crew);
  await read(
    'the record of another resident',
    false,
    'issues/$once/reporters/$b',
    tokenA,
  );
  result(
    'all lists of all residents',
    false,
    await answerOf(() => queryCollectionGroup('seenIssues', tokenB)),
  );
  result(
    'the reporters of every issue',
    false,
    await answerOf(() => queryCollectionGroup('reporters', tokenB)),
  );

  stdout.writeln('--- photos before and after');
  final fixed = await issue(
    status: 'fixed',
    fixedAgo: const Duration(days: 6, hours: 23),
  );
  final old = await issue(
    status: 'fixed',
    fixedAgo: const Duration(days: 7, minutes: 1),
  );
  final open = await issue();
  final planned = await issue(status: 'planned');
  for (final (name, token, ok) in [
    ('a resident', tokenB, true),
    ('nobody', null, false),
  ]) {
    await read('$name: before', ok, 'photos/$fixed-main', token);
    await read('$name: after', ok, 'photos/$fixed-after', token);
  }
  for (final (name, path) in [
    ('another photo of the report', 'photos/$fixed-extra'),
    ('before, fixed 7 days ago', 'photos/$old-main'),
    ('after, fixed 7 days ago', 'photos/$old-after'),
    ('an open issue', 'photos/$open-main'),
    ('a planned issue', 'photos/$planned-main'),
    ('a photo that is not there', 'photos/$open-after'),
  ]) {
    await read(name, false, path, tokenB);
  }
  await read('crew: an open issue', true, 'photos/$open-main', crew);
  for (final (field, value) in [
    (null, null),
    ('issueId', fixed),
    ('kind', 'after'),
    ('takenBy', a),
  ]) {
    result(
      'a list of photos${field == null ? '' : ' by "$field"'}',
      false,
      await answerOf(
        () => queryCollection('photos', tokenB, field: field, value: value),
      ),
    );
  }

  stdout.writeln('--- the id of an "after" photo');
  // A resident's own report whose photo takes that id.
  for (final (name, suffix, ok) in [
    ('a report with a usual photo id', 'p', true),
    ('a report that takes the id "<issue>-after"', 'after', false),
  ]) {
    final id = '$run-${next++}', photoId = '$open-$suffix';
    created.addAll(['reports/$id', 'photos/$photoId', 'issues/$id']);
    result(
      name,
      ok,
      await answerOf(
        () => commit([
          setWrite(
            'photos/$photoId',
            {
              'issueId': id,
              'takenBy': b,
              'kind': 'report',
              'jpeg': Uint8List(10),
            },
            serverTimes: ['takenAt'],
          ),
          setWrite(
            'issues/$id',
            {
              ...issueFields,
              'photoId': photoId,
              'status': 'received',
              'isUrgent': false,
              'reportersCount': 1,
            }..remove('createdAt'),
            serverTimes: ['createdAt'],
          ),
          setWrite(
            'reports/$id',
            {
              'userId': b,
              'issueId': id,
              'photoId': photoId,
              'type': issueFields['type'],
              'description': '',
            },
            serverTimes: ['createdAt'],
          ),
        ], tokenB),
      ),
    );
  }

  await commit([for (final path in created) deleteWrite(path)], adminToken);
  stdout.writeln('${checks - failures} of $checks checks passed.');
  exit(failures == 0 ? 0 : 1);
}
