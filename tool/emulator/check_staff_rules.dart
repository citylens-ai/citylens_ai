// Checks the rules of the staff accounts (SF-20, SF-21) on the LOCAL
// emulators. Run it after seed.dart:
//
//   dart run tool/emulator/check_staff_rules.dart [rules file]
//
// It creates its own accounts and documents. The accounts stay in the
// emulator until the next seed.dart; the documents are deleted at the end.

import 'dart:io';
import 'dart:math';

import 'emulator_api.dart';
import 'seed_data.dart';

Future<void> main(List<String> arguments) async {
  try {
    await requireEmulator();
    await loadRules(arguments.firstOrNull ?? 'firestore.rules');
  } on StateError catch (e) {
    stderr.writeln(e.message);
    exit(1);
  }

  final resident = await signIn(seedResident.email, seedPassword);
  final crew = await signIn(seedCrew.email, seedPassword);
  final manager = await signIn(seedManager.email, seedPassword);

  final random = Random();
  final run = DateTime.now().millisecondsSinceEpoch;
  final created = <String>[];
  var count = 0;
  var failures = 0;

  void report(String name, bool ok, String answer) {
    count++;
    if (!ok) failures++;
    stdout.writeln('${ok ? 'ok  ' : 'FAIL'}  $name: $answer');
  }

  Future<void> check(
    String name,
    Future<Object?> Function() action, {
    required bool allowed,
  }) async {
    var answer = 'allowed';
    try {
      await action();
    } on EmulatorException catch (e) {
      answer = e.isPermissionDenied
          ? 'denied'
          : allowed && e.statusCode == 404
          ? 'allowed' // the document does not exist, and that may be known
          : 'unexpected error $e';
    }
    report(name, answer == (allowed ? 'allowed' : 'denied'), answer);
  }

  String newCode() {
    const letters = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    return [for (var i = 0; i < 8; i++) letters[random.nextInt(letters.length)]]
        .join();
  }

  var addresses = 0;
  String newAddress() => 'worker$run-${addresses++}@example.com';

  /// The two documents of a new worker, as the app writes them.
  List<Map<String, Object?>> worker(
    String uid,
    String code,
    String email, {
    Map<String, Object?> user = const {},
    Map<String, Object?> lookup = const {},
    bool withUser = true,
    bool withCode = true,
  }) {
    created.addAll(['users/$uid', 'staffCodes/$code']);
    return [
      if (withUser)
        setWrite(
          'users/$uid',
          {
            'name': 'Test worker',
            'role': 'crew',
            'createdBy': seedManager.uid,
            'staffCode': code,
            'active': true,
            'firstPassword': true,
            ...user,
          },
          serverTimes: ['createdAt'],
        ),
      if (withCode)
        setWrite('staffCodes/$code', {'uid': uid, 'email': email, ...lookup}),
    ];
  }

  /// A finished worker, made by the manager through the rules.
  Future<({String uid, String token, String code, String email})>
  newWorker() async {
    final email = newAddress();
    final code = newCode();
    final account = await signUp(email, seedPassword);
    await commit(worker(account.uid, code, email), manager);
    return (uid: account.uid, token: account.token, code: code, email: email);
  }

  stdout.writeln('Adding a worker:');
  await check('manager adds a worker', newWorker, allowed: true);
  for (final (name, token) in [
    ('resident', resident),
    ('crew', crew),
    ('not signed in', null),
  ]) {
    await check(
      '$name adds a worker',
      () => commit(worker('new-$run-$name', newCode(), newAddress()), token),
      allowed: false,
    );
  }
  for (final (name, user) in <(String, Map<String, Object?>)>[
    ('role manager', {'role': 'manager'}),
    ('role resident', {'role': 'resident'}),
    ('another creator', {'createdBy': seedCrew.uid}),
    ('an extra field', {'email': 'x@example.com'}),
    ('no name', {'name': ''}),
    ('a long name', {'name': 'x' * 61}),
    ('switched off', {'active': false}),
    ('another code', {'staffCode': 'ABCD2345'}),
  ]) {
    await check(
      'manager adds: $name',
      () => commit(
        worker('new-$run-${count}x', newCode(), newAddress(), user: user),
        manager,
      ),
      allowed: false,
    );
  }
  for (final code in ['ABCD234', 'abcd2345', 'ABCD0345', 'ABCDI345']) {
    await check(
      'manager adds: the code $code',
      () => commit(worker('new-$run-$code', code, newAddress()), manager),
      allowed: false,
    );
  }
  await check(
    'manager adds: no code document',
    () => commit(
      worker('new-$run-a', newCode(), newAddress(), withCode: false),
      manager,
    ),
    allowed: false,
  );
  await check(
    'manager adds: no user document',
    () => commit(
      worker('new-$run-b', newCode(), newAddress(), withUser: false),
      manager,
    ),
    allowed: false,
  );
  await check(
    'manager adds: the code document says more',
    () => commit(
      worker('new-$run-c', newCode(), newAddress(), lookup: {'name': 'x'}),
      manager,
    ),
    allowed: false,
  );

  final one = await newWorker();
  final two = await newWorker();
  await check(
    'manager adds: a code that is taken',
    () => commit(worker('new-$run-d', one.code, newAddress()), manager),
    allowed: false,
  );
  for (final user in [seedResident, seedManager, seedCrew]) {
    await check(
      'manager turns an existing ${user.role} into a new worker',
      () async {
        final writes = worker(user.uid, newCode(), user.email);
        created.remove('users/${user.uid}');
        await commit(writes, manager);
        return null;
      },
      allowed: false,
    );
  }

  stdout.writeln('Nobody gives a role:');
  for (final (name, uid, token) in [
    ('resident to himself', seedResident.uid, resident),
    ('crew to himself', seedCrew.uid, crew),
    ('manager to a resident', seedResident.uid, manager),
    ('manager to crew', one.uid, manager),
  ]) {
    for (final role in ['crew', 'manager']) {
      if (name.contains('crew') && role == 'crew') continue;
      await check(
        '$name: $role',
        () => commit([
          updateWrite('users/$uid', {'role': role}),
        ], token),
        allowed: false,
      );
    }
  }
  final half = await signUp(newAddress(), seedPassword);
  await check(
    'a half-made account makes itself crew',
    () => commit(worker(half.uid, newCode(), 'x@example.com'), half.token),
    allowed: false,
  );
  await check(
    'a half-made account reads a photo',
    () => getDocument('photos/seed-dup-base-photo', half.token),
    allowed: false,
  );

  stdout.writeln('Reading accounts:');
  await check(
    'manager lists the crew',
    () => queryCollection('users', manager, field: 'role', value: 'crew'),
    allowed: true,
  );
  await check(
    'manager reads a worker',
    () => getDocument('users/${one.uid}', manager),
    allowed: true,
  );
  await check(
    'manager asks for an account that does not exist',
    () => getDocument('users/nobody-$run', manager),
    allowed: true,
  );
  await check(
    'manager reads a resident',
    () => getDocument('users/${seedResident.uid}', manager),
    allowed: false,
  );
  for (final role in ['resident', 'manager']) {
    await check(
      'manager lists role $role',
      () => queryCollection('users', manager, field: 'role', value: role),
      allowed: false,
    );
  }
  await check(
    'manager lists everybody',
    () => queryCollection('users', manager),
    allowed: false,
  );
  for (final (name, token) in [
    ('resident', resident),
    ('crew', crew),
    ('not signed in', null),
  ]) {
    await check(
      '$name lists the crew',
      () => queryCollection('users', token, field: 'role', value: 'crew'),
      allowed: false,
    );
    await check(
      '$name reads a worker',
      () => getDocument('users/${one.uid}', token),
      allowed: false,
    );
  }

  stdout.writeln('Codes:');
  await check(
    'read a code without sign-in',
    () => getDocument('staffCodes/${one.code}', null),
    allowed: true,
  );
  await check(
    'read a code that does not exist',
    () => getDocument('staffCodes/${newCode()}', null),
    allowed: true,
  );
  for (final (name, token) in [
    ('not signed in', null),
    ('resident', resident),
    ('crew', crew),
    ('manager', manager),
  ]) {
    await check(
      '$name lists the codes',
      () => queryCollection('staffCodes', token),
      allowed: false,
    );
    await check(
      '$name searches a code by uid',
      () => queryCollection('staffCodes', token, field: 'uid', value: one.uid),
      allowed: false,
    );
  }
  for (final (name, token) in [('worker', one.token), ('manager', manager)]) {
    await check(
      '$name deletes a code',
      () => commit([deleteWrite('staffCodes/${one.code}')], token),
      allowed: false,
    );
    await check(
      '$name moves a code to another account',
      () => commit([
        updateWrite('staffCodes/${one.code}', {'uid': two.uid}),
      ], token),
      allowed: false,
    );
    await check(
      '$name changes the code of a worker',
      () => commit([
        updateWrite('users/${one.uid}', {'staffCode': two.code}),
      ], token),
      allowed: false,
    );
    await check(
      '$name changes who created a worker',
      () => commit([
        updateWrite('users/${one.uid}', {'createdBy': 'x'}),
      ], token),
      allowed: false,
    );
  }

  stdout.writeln('The email of a code:');
  Future<void> setAddresses(
    String name,
    Map<String, Object?> data,
    String? token, {
    required bool allowed,
  }) => check(
    name,
    () => commit([updateWrite('staffCodes/${one.code}', data)], token),
    allowed: allowed,
  );
  final next = newAddress();
  await setAddresses(
    'another worker sets a waiting email',
    {'newEmail': next},
    two.token,
    allowed: false,
  );
  await setAddresses(
    'manager sets a waiting email',
    {'newEmail': next},
    manager,
    allowed: false,
  );
  await setAddresses(
    'another worker sets the email',
    {'email': two.email},
    two.token,
    allowed: false,
  );
  await setAddresses(
    'worker sets an email that was not confirmed',
    {'email': next},
    one.token,
    allowed: false,
  );
  await setAddresses(
    'worker sets something that is not a text',
    {'newEmail': 5},
    one.token,
    allowed: false,
  );
  await setAddresses(
    'worker adds another field',
    {'newEmail': next, 'phone': 'x'},
    one.token,
    allowed: false,
  );
  await setAddresses(
    'worker sets a waiting email',
    {'newEmail': next},
    one.token,
    allowed: true,
  );

  await askEmailChange(one.token, next);
  report(
    'before the link: the old email signs in',
    (await signIn(one.email, seedPassword)).isNotEmpty,
    'signed in',
  );
  await openNewestLink(next);
  final after = await signIn(next, seedPassword);
  var oldWorks = true;
  try {
    await signIn(one.email, seedPassword);
  } on EmulatorException {
    oldWorks = false;
  }
  report('after the link: only the new email signs in', !oldWorks, 'ok');
  await setAddresses(
    'worker finishes the change',
    {'email': next, 'oldEmail': one.email},
    after,
    allowed: true,
  );

  stdout.writeln('The first password:');
  Future<void> first(String name, Object? value, {required bool allowed}) =>
      check(
        name,
        () => commit([
          updateWrite('users/${one.uid}', {'firstPassword': value}),
        ], after),
        allowed: allowed,
      );
  await check(
    'another worker answers the message',
    () => commit([
      updateWrite('users/${one.uid}', {'firstPassword': false}),
    ], two.token),
    allowed: false,
  );
  await first('worker writes something else', 'x', allowed: false);
  await first('worker answers the message', false, allowed: true);
  await first('worker brings the message back', true, allowed: false);
  await check(
    'a resident adds the field',
    () => commit([
      updateWrite('users/${seedResident.uid}', {'firstPassword': false}),
    ], resident),
    allowed: false,
  );

  stdout.writeln('Switching off:');
  Future<void> switchTo(
    String name,
    bool active, {
    required String uid,
    required String? token,
    required bool allowed,
    Map<String, Object?> more = const {},
  }) => check(
    name,
    () => commit([
      updateWrite('users/$uid', {'active': active, ...more}),
    ], token),
    allowed: allowed,
  );
  for (final (name, uid, token) in [
    ('crew switches a worker off', two.uid, crew),
    ('resident switches a worker off', two.uid, resident),
    ('worker switches himself off', two.uid, two.token),
    ('manager switches a resident off', seedResident.uid, manager),
    ('manager switches a manager off', seedManager.uid, manager),
  ]) {
    await switchTo(name, false, uid: uid, token: token, allowed: false);
  }
  await switchTo(
    'manager switches off and renames',
    false,
    uid: two.uid,
    token: manager,
    more: {'name': 'x'},
    allowed: false,
  );

  // A copy of a seeded issue, so that closing it changes no test data.
  final documents = buildSeedDocuments(DateTime.now());
  Map<String, Object?> seeded(String path) => {
    ...documents.firstWhere((document) => document.path == path).data,
  };
  final issueId = 'staff-$run';
  created.addAll([
    'issues/$issueId',
    'photos/$issueId-after',
    'issueClosures/$issueId',
  ]);
  await commit([
    setWrite('issues/$issueId', {
      ...seeded('issues/seed-dup-base'),
      'status': 'received',
    }),
  ], adminToken);

  Future<void> closeTask(String uid, String token) => commit([
    setWrite(
      'photos/$issueId-after',
      {
        ...seeded('photos/seed-dup-base-photo')..remove('takenAt'),
        'issueId': issueId,
        'takenBy': uid,
        'kind': 'after',
      },
      serverTimes: ['takenAt'],
    ),
    {
      ...updateWrite('issues/$issueId', {
        'status': 'fixed',
        'verificationResult': 'not_verified',
      }),
      'updateTransforms': [
        {'fieldPath': 'closedAt', 'setToServerValue': 'REQUEST_TIME'},
      ],
    },
    setWrite(
      'issueClosures/$issueId',
      {'issueId': issueId, 'closedBy': uid},
      serverTimes: ['closedAt'],
    ),
  ], token);

  Future<Object?> readReports(String token) => queryCollection(
    'reports',
    token,
    field: 'issueId',
    value: 'seed-dup-base',
  );

  await check(
    'an active worker reads reports',
    () => readReports(two.token),
    allowed: true,
  );
  await switchTo(
    'manager switches a worker off',
    false,
    uid: two.uid,
    token: manager,
    allowed: true,
  );

  Future<void> refused(String who, String token) async {
    await check('$who reads reports', () => readReports(token), allowed: false);
    await check(
      '$who reads a photo',
      () => getDocument('photos/seed-dup-base-photo', token),
      allowed: false,
    );
    await check(
      '$who closes a task',
      () => closeTask(two.uid, token),
      allowed: false,
    );
    await switchTo(
      '$who switches himself on',
      true,
      uid: two.uid,
      token: token,
      allowed: false,
    );
  }

  await refused('a removed worker', two.token);
  await askPasswordReset(two.email);
  const newPassword = 'another-password-1';
  await openNewestLink(two.email, newPassword: newPassword);
  await refused(
    'a removed worker, after a password reset,',
    await signIn(two.email, newPassword),
  );
  await switchTo(
    'manager switches the worker on again',
    true,
    uid: two.uid,
    token: manager,
    allowed: true,
  );
  final back = await signIn(two.email, newPassword);
  await check(
    'the worker reads reports',
    () => readReports(back),
    allowed: true,
  );
  await check(
    'the worker closes a task',
    () => closeTask(two.uid, back),
    allowed: true,
  );

  stdout.writeln('Accounts from before (no new fields):');
  await check('crew reads reports', () => readReports(crew), allowed: true);
  await check(
    'crew saves a name and a language',
    () => commit([
      updateWrite('users/${seedCrew.uid}', {'language': 'he'}),
    ], crew),
    allowed: true,
  );
  await switchTo(
    'manager switches old crew off',
    false,
    uid: seedCrew.uid,
    token: manager,
    allowed: true,
  );
  await check('it is refused', () => readReports(crew), allowed: false);
  await switchTo(
    'manager switches old crew on',
    true,
    uid: seedCrew.uid,
    token: manager,
    allowed: true,
  );
  final signedUp = newAddress();
  final newResident = await signUp(signedUp, seedPassword);
  created.add('users/${newResident.uid}');
  await check(
    'a released app signs up a resident',
    () => commit([
      setWrite(
        'users/${newResident.uid}',
        {'email': signedUp, 'role': 'resident', 'language': 'he'},
        serverTimes: ['createdAt'],
      ),
    ], newResident.token),
    allowed: true,
  );

  await commit([for (final path in created) deleteWrite(path)], adminToken);
  // "active" was added to the seeded crew account; put it back.
  await commit([
    setWrite('users/${seedCrew.uid}', seeded('users/${seedCrew.uid}')),
  ], adminToken);
  stdout.writeln(
    failures == 0 ? 'All $count checks passed.' : '$failures of $count failed.',
  );
  exit(failures == 0 ? 0 : 1);
}
