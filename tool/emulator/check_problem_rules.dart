// Checks the rules of SF-8 (problems with a task, closing without a repair) on
// the LOCAL emulators. Run it after seed.dart:
//
//   dart run tool/emulator/check_problem_rules.dart
//
// It makes its own issues and deletes them at the end.

import 'dart:io';
import 'dart:typed_data';

import 'emulator_api.dart';
import 'seed_data.dart';

const _issue = 'problem-check';
const _issuePath = 'issues/$_issue';
const _problem = 'taskProblems/$_issue';
const _photo = 'photos/problem-check-photo';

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
  final now = DateTime.now();
  var checks = 0, failures = 0;

  Future<void> check(
    String name,
    bool allowed,
    Future<void> Function() action,
  ) async {
    checks++;
    String answer;
    try {
      await action();
      answer = 'allowed';
    } on EmulatorException catch (e) {
      answer = e.isPermissionDenied ? 'denied' : 'unexpected error $e';
    }
    final ok = answer == (allowed ? 'allowed' : 'denied');
    if (!ok) failures++;
    stdout.writeln('${ok ? 'ok  ' : 'FAIL'}  $answer: $name');
  }

  Map<String, Object?> photo({
    String kind = 'escalation',
    String by = 'seed-crew',
    String issueId = _issue,
    int size = 10,
  }) => {
    'issueId': issueId,
    'takenBy': by,
    'kind': kind,
    'jpeg': Uint8List(size),
  };

  /// An open issue with a main photo, and no problem. [state]: a problem that
  /// was already reported by the crew.
  Future<void> reset({
    String status = 'received',
    String? state,
    DateTime? until,
    bool noRepair = false,
  }) async {
    await commit([
      for (final path in [
        _problem,
        _photo,
        'issueClosures/$_issue',
        'photos/$_issue-after',
      ])
        deleteWrite(path),
      setWrite('photos/problem-check-main', {
        ...photo(kind: 'report', by: seedResident.uid),
        'takenAt': now,
      }),
      setWrite(_issuePath, {
        'type': 'pothole',
        'severity': 3,
        'status': status,
        'lat': 10.0,
        'lng': 10.0,
        'geohash': 's1z0gs3y0',
        'priorityScore': 32,
        'reportersCount': 1,
        'isUrgent': false,
        'createdAt': now,
        'descriptionHe': 'TEST',
        'descriptionAr': 'TEST',
        'photoId': 'problem-check-main',
        if (status == 'fixed') 'closedAt': now,
        if (noRepair) 'noRepair': true,
      }),
      if (state != null)
        setWrite(_problem, {
          'issueId': _issue,
          'state': state,
          'reason': 'contractor',
          'reportedBy': seedCrew.uid,
          'reportedAt': now.subtract(const Duration(hours: 1)),
          'postponedUntil': ?until,
        }),
    ], adminToken);
  }

  Map<String, Object?> problem({
    String reason = 'contractor',
    String by = 'seed-crew',
    Map<String, Object?> more = const {},
    bool serverTime = true,
  }) => setWrite(
    _problem,
    {
      'issueId': _issue,
      'state': 'waiting',
      'reason': reason,
      'reportedBy': by,
      if (!serverTime) 'reportedAt': now,
      ...more,
    },
    serverTimes: [if (serverTime) 'reportedAt'],
  );
  Map<String, Object?> photoWrite(
    Map<String, Object?> data, [
    String path = _photo,
  ]) => setWrite(path, data, serverTimes: ['takenAt']);
  const named = {'photoId': 'problem-check-photo'};

  Map<String, Object?> serverTimed(Map<String, Object?> write, String field) =>
      {
        ...write,
        'updateTransforms': [
          {'fieldPath': field, 'setToServerValue': 'REQUEST_TIME'},
        ],
      };
  Map<String, Object?> decision(
    String state, {
    String by = 'seed-manager',
    DateTime? until,
    Map<String, Object?> more = const {},
  }) {
    final write = updateWrite(_problem, {
      'state': state,
      'decidedBy': by,
      'postponedUntil': ?until,
      ...more,
    });
    // Named in the mask without a value: the field is deleted.
    if (until == null) {
      ((write['updateMask']! as Map)['fieldPaths'] as List).add(
        'postponedUntil',
      );
    }
    return serverTimed(write, 'decidedAt');
  }

  Map<String, Object?> closeIssue([Map<String, Object?> more = const {}]) =>
      serverTimed(
        updateWrite(_issuePath, {'status': 'fixed', 'noRepair': true, ...more}),
        'closedAt',
      );
  final tomorrow = now.add(const Duration(days: 1));
  final yesterday = now.subtract(const Duration(days: 1));

  stdout.writeln('--- reporting a problem');
  for (final (name, token, by, ok) in [
    ('crew', crew, seedCrew.uid, true),
    ('a manager', manager, seedManager.uid, true),
    ('a resident', resident, seedResident.uid, false),
    ('nobody', null, seedCrew.uid, false),
    ('crew in the name of another', crew, seedManager.uid, false),
  ]) {
    await reset();
    await check(name, ok, () => commit([problem(by: by)], token));
  }
  for (final reason in [
    'missing_materials',
    'contractor',
    'safety',
    'wrong_place',
    'not_found',
  ]) {
    await reset(status: 'planned');
    await check(
      'reason $reason, planned issue',
      true,
      () => commit([problem(reason: reason)], crew),
    );
  }
  for (final (name, reason, more, ok)
      in <(String, String, Map<String, Object?>, bool)>[
        ('other with a text', 'other', {'text': 'x' * 120}, true),
        ('other without a text', 'other', {}, false),
        ('other with an empty text', 'other', {'text': ''}, false),
        ('a text of 121', 'other', {'text': 'x' * 121}, false),
        ('a text with another reason', 'safety', {'text': 'x'}, false),
        ('an unknown reason', 'lunch', {}, false),
        ('already decided', 'safety', {'state': 'closed'}, false),
        ('an unknown field', 'safety', {'name': 'x'}, false),
        ('a wrong issue id', 'safety', {'issueId': 'x'}, false),
      ]) {
    await reset();
    await check(
      name,
      ok,
      () => commit([problem(reason: reason, more: more)], crew),
    );
  }
  await reset();
  await check(
    'the time of the phone',
    false,
    () => commit([problem(serverTime: false)], crew),
  );
  await reset(status: 'fixed');
  await check('a closed issue', false, () => commit([problem()], crew));

  stdout.writeln('--- two workers, and again after a decision');
  for (final (name, state, until, ok) in [
    ('while it waits', 'waiting', null, false),
    ('before the day it was postponed to', 'postponed', tomorrow, false),
    ('after that day', 'postponed', yesterday, true),
    ('after "back to the route"', 'route', null, true),
  ]) {
    await reset(state: state, until: until);
    await check(name, ok, () => commit([problem()], crew));
  }

  stdout.writeln('--- the photo');
  Future<void> photoCheck(
    String name,
    bool ok,
    List<Map<String, Object?>> writes, {
    String? state,
    String? token,
  }) async {
    await reset(state: state);
    await check(name, ok, () => commit(writes, token ?? crew));
  }

  final withPhoto = problem(more: named);
  await photoCheck('with its problem', true, [withPhoto, photoWrite(photo())]);
  await photoCheck('with a replaced problem', true, [
    withPhoto,
    photoWrite(photo()),
  ], state: 'route');
  await photoCheck('without a problem', false, [photoWrite(photo())]);
  await photoCheck('added to a problem later', false, [
    photoWrite(photo()),
  ], state: 'waiting');
  await photoCheck('a problem that does not name it', false, [
    problem(),
    photoWrite(photo()),
  ]);
  await photoCheck('a problem with a missing photo', false, [withPhoto]);
  await photoCheck('a photo of a resident', false, [
    problem(more: {'photoId': 'problem-check-main'}),
  ]);
  await photoCheck('another kind', false, [
    withPhoto,
    photoWrite(photo(kind: 'after')),
  ]);
  await photoCheck('of somebody else', false, [
    withPhoto,
    photoWrite(photo(by: seedManager.uid)),
  ]);
  await photoCheck('too large', false, [
    withPhoto,
    photoWrite(photo(size: 900 * 1024)),
  ]);
  await photoCheck('an id of an "after" photo', false, [
    problem(more: {'photoId': '$_issue-after'}),
    photoWrite(photo(), 'photos/$_issue-after'),
  ]);
  await photoCheck('by a resident', false, [
    problem(by: seedResident.uid, more: named),
    photoWrite(photo(by: seedResident.uid)),
  ], token: resident);

  stdout.writeln('--- reading');
  for (final (name, token, ok) in [
    ('crew', crew, true),
    ('a manager', manager, true),
    ('a resident', resident, false),
    ('nobody', null, false),
  ]) {
    await reset();
    await commit([withPhoto, photoWrite(photo())], crew);
    await check('$name: a problem', ok, () => getDocument(_problem, token));
    await check(
      '$name: all problems',
      ok,
      () => queryCollection('taskProblems', token),
    );
    await check('$name: the photo', ok, () => getDocument(_photo, token));
  }

  stdout.writeln('--- the decision');
  for (final from in ['waiting', 'postponed']) {
    for (final (name, writes) in [
      ('back to the route', [decision('route')]),
      ('postpone', [decision('postponed', until: tomorrow)]),
      ('close without a repair', [decision('closed'), closeIssue()]),
    ]) {
      for (final (who, token, ok) in [
        ('a manager', manager, true),
        ('crew', crew, false),
        ('a resident', resident, false),
      ]) {
        await reset(state: from, until: from == 'postponed' ? tomorrow : null);
        await check('$from, $name, $who', ok, () => commit(writes, token));
      }
    }
  }
  for (final (name, state, writes) in [
    ('already back in the route', 'route', [decision('route')]),
    ('already closed', 'closed', [decision('route')]),
    (
      'postpone to the past',
      'waiting',
      [decision('postponed', until: yesterday)],
    ),
    (
      'postpone for two years',
      'waiting',
      [decision('postponed', until: now.add(const Duration(days: 730)))],
    ),
    ('postpone without a day', 'waiting', [decision('postponed')]),
    ('a day with "route"', 'waiting', [decision('route', until: tomorrow)]),
    (
      'in the name of another',
      'waiting',
      [decision('route', by: seedCrew.uid)],
    ),
    (
      'changing the reason',
      'waiting',
      [
        decision('route', more: {'reason': 'safety'}),
      ],
    ),
    ('"closed", and the issue stays open', 'waiting', [decision('closed')]),
    (
      '"route", and the issue is closed',
      'waiting',
      [decision('route'), closeIssue()],
    ),
    ('back to waiting', 'postponed', [decision('waiting')]),
  ]) {
    await reset(state: state, until: state == 'postponed' ? tomorrow : null);
    await check(name, false, () => commit(writes, manager));
  }
  await reset(status: 'fixed', state: 'waiting');
  await check(
    'a decision about a closed issue',
    false,
    () => commit([decision('route')], manager),
  );

  stdout.writeln('--- closing without a repair');
  for (final (name, state, writes) in [
    ('without a problem', null, [closeIssue()]),
    (
      'a problem reported in the same write',
      null,
      [
        problem(by: seedManager.uid, more: {'state': 'closed'}),
        closeIssue(),
      ],
    ),
    ('without a decision', 'waiting', [closeIssue()]),
    ('after "back to the route"', 'route', [decision('closed'), closeIssue()]),
    (
      'noRepair: false',
      'waiting',
      [
        decision('closed'),
        closeIssue({'noRepair': false}),
      ],
    ),
    (
      'with another field',
      'waiting',
      [
        decision('closed'),
        closeIssue({'severity': 1}),
      ],
    ),
    (
      'without noRepair',
      'waiting',
      [
        decision('closed'),
        serverTimed(updateWrite(_issuePath, {'status': 'fixed'}), 'closedAt'),
      ],
    ),
  ]) {
    await reset(state: state);
    await check(name, false, () => commit(writes, manager));
  }
  await reset(status: 'fixed', state: 'waiting');
  await check(
    'an issue that is already fixed',
    false,
    () => commit([decision('closed'), closeIssue()], manager),
  );

  Map<String, Object?> closure(String uid, [Map<String, Object?>? ai]) =>
      setWrite(
        'issueClosures/$_issue',
        {'issueId': _issue, 'closedBy': uid, ...?ai},
        serverTimes: ['closedAt'],
      );

  stdout.writeln('--- the normal closing (SF-5), as in v0.1 and v0.2');
  for (final state in [null, 'waiting', 'postponed', 'route']) {
    await reset(state: state, until: state == 'postponed' ? tomorrow : null);
    await check(
      'with the problem: $state',
      true,
      () => commit([
        photoWrite(photo(kind: 'after'), 'photos/$_issue-after'),
        serverTimed(
          updateWrite(_issuePath, {
            'status': 'fixed',
            'verificationResult': 'not_verified',
          }),
          'closedAt',
        ),
        closure(seedCrew.uid),
      ], crew),
    );
  }

  stdout.writeln('--- with the answer of the AI (SF-24)');
  List<Map<String, Object?>> normalClosing(Map<String, Object?> ai) => [
    photoWrite(photo(kind: 'after'), 'photos/$_issue-after'),
    serverTimed(
      updateWrite(_issuePath, {
        'status': 'fixed',
        'verificationResult': 'not_verified',
      }),
      'closedAt',
    ),
    closure(seedCrew.uid, ai),
  ];
  const aiFields = [
    {'verificationResult': 'fixed'},
    {'verificationResult': 'fixed', 'verificationConfidence': 0.9},
    {
      'verificationResult': 'not_fixed',
      'verificationConfidence': 0.9,
      'closeReason': 'other',
    },
  ];
  for (final ai in aiFields) {
    await reset(state: 'waiting');
    await check(
      'a normal closing with a reported problem, $ai',
      true,
      () => commit(normalClosing(ai), crew),
    );
  }
  for (final ai in [
    const <String, Object?>{},
    ...aiFields,
    {'verificationConfidence': 0.9},
    {'closeReason': 'other'},
  ]) {
    await reset(state: 'waiting');
    await check(
      'without a repair, and a closure with $ai',
      ai.isEmpty,
      () => commit([
        decision('closed'),
        closeIssue(),
        closure(seedManager.uid, ai),
      ], manager),
    );
  }

  stdout.writeln('--- before and after (SF-22)');
  await reset(status: 'fixed');
  await check(
    'a resident opens the main photo of a fixed issue',
    true,
    () => getDocument('photos/problem-check-main', resident),
  );
  await reset(status: 'fixed', noRepair: true);
  await check(
    'but not when nothing was repaired',
    false,
    () => getDocument('photos/problem-check-main', resident),
  );

  stdout.writeln('--- a worker who was switched off (SF-21)');
  const crewPath = 'users/seed-crew';
  await reset();
  await commit([
    updateWrite(crewPath, {'active': false}),
  ], adminToken);
  try {
    await check('reports', false, () => commit([problem()], crew));
    await check('reads', false, () => getDocument(_problem, crew));
  } finally {
    await commit([
      updateWrite(crewPath, {'active': true}),
    ], adminToken);
  }

  stdout.writeln('--- deleting');
  await reset(state: 'closed');
  await check(
    'a manager deletes a problem',
    false,
    () => commit([deleteWrite(_problem)], manager),
  );

  await reset();
  await commit([
    deleteWrite(_issuePath),
    deleteWrite('photos/problem-check-main'),
  ], adminToken);
  stdout.writeln('${checks - failures} of $checks checks passed.');
  exit(failures == 0 ? 0 : 1);
}
