// Checks the rules of SF-25 (a resident deletes the own account) on the LOCAL
// emulators. Run it after seed.dart:
//
//   dart run tool/emulator/check_delete_rules.dart
//
// It makes its own accounts and documents, and deletes the documents at the
// end. The seed accounts are only used for writes that must be refused.

import 'dart:io';

import 'emulator_api.dart';
import 'seed_data.dart';

typedef _Write = Map<String, Object?>;
typedef _Account = ({String uid, String token, String email});

Future<void> main() async {
  try {
    await requireEmulator();
  } on StateError catch (e) {
    stderr.writeln(e.message);
    exit(1);
  }

  final run = 'delete-${DateTime.now().millisecondsSinceEpoch}';
  final crew = await signIn(seedCrew.email, seedPassword);
  final manager = await signIn(seedManager.email, seedPassword);
  final other = await signIn(seedResident2.email, seedPassword);
  final created = <String>{};
  var next = 0, checks = 0, failures = 0;

  void result(String name, bool ok, [Object? detail]) {
    checks++;
    if (!ok) failures++;
    stdout.writeln(
      '${ok ? 'ok  ' : 'FAIL'}  $name${ok || detail == null ? '' : ': $detail'}',
    );
  }

  Future<void> allowed(String name, List<_Write> writes, String? token) async {
    try {
      await commit(writes, token);
      result(name, true);
    } on EmulatorException catch (e) {
      result(name, false, e);
    }
  }

  Future<void> refused(String name, List<_Write> writes, String? token) async {
    final paths = [
      for (final write in writes)
        (write['delete'] ?? (write['update']! as Map)['name']).toString().split(
          '/documents/',
        )[1],
    ];
    Future<List<String>> state() async => [
      for (final path in paths)
        await getDocument(
          path,
          adminToken,
        ).then((document) => '$document', onError: (Object e) => 'missing'),
    ];
    final before = await state();
    try {
      await commit(writes, token);
      result(name, false, 'it was allowed');
    } on EmulatorException catch (e) {
      final same = '${await state()}' == '$before';
      result(name, e.isPermissionDenied && same, e);
    }
  }

  Map<String, Object?> report(String uid, [String text = 'my text']) => {
    'userId': uid,
    'issueId': '$run-issue',
    'photoId': '$run-photo',
    'type': 'waste',
    'description': text,
    'createdAt': DateTime.now(),
  };

  /// A new account with a document, [reports] reports and [seen] marks.
  Future<_Account> account({
    String role = 'resident',
    int reports = 1,
    int seen = 1,
    bool? active,
    bool hasDocument = true,
  }) async {
    final email = '$run-${next++}@example.com';
    final (:uid, :token) = await signUp(email, seedPassword);
    final writes = [
      if (hasDocument)
        setWrite('users/$uid', {
          'email': email,
          'role': role,
          'createdAt': DateTime.now(),
          'language': 'he',
          'active': ?active,
        }),
      for (var i = 0; i < reports; i++)
        setWrite('reports/$uid-$i', report(uid)),
      for (var i = 0; i < seen; i++)
        setWrite('users/$uid/seenIssues/$uid-$i', {'day': DateTime.now()}),
    ];
    await commit(writes, adminToken);
    created.addAll([
      'users/$uid',
      for (var i = 0; i < reports; i++) 'reports/$uid-$i',
      for (var i = 0; i < seen; i++) 'users/$uid/seenIssues/$uid-$i',
    ]);
    return (uid: uid, token: token, email: email);
  }

  _Write clear(String uid, [int i = 0]) =>
      updateWrite('reports/$uid-$i', {'description': ''});
  _Write unmark(String uid, [int i = 0]) =>
      deleteWrite('users/$uid/seenIssues/$uid-$i');

  for (final status in ['received', 'planned', 'fixed']) {
    final issue = buildSeedDocuments(DateTime.now())
        .firstWhere((document) => document.path == 'issues/seed-dup-base')
        .data;
    await commit([
      setWrite('issues/$run-issue', {...issue, 'status': status}),
    ], adminToken);
    created.add('issues/$run-issue');
    final a = await account(reports: 10, seen: 10);
    await allowed('$status: deletes the own document', [
      deleteWrite('users/${a.uid}'),
    ], a.token);
    await allowed('$status: then clears 10 own texts at once', [
      for (var i = 0; i < 10; i++) clear(a.uid, i),
    ], a.token);
    await allowed('$status: then deletes 10 marks at once', [
      for (var i = 0; i < 10; i++) unmark(a.uid, i),
    ], a.token);
    await allowed('$status: clears them again (a second try)', [
      for (var i = 0; i < 10; i++) clear(a.uid, i),
    ], a.token);
  }

  // The issue is fixed from here on, so the rule of SF-19 does not help.
  final b = await account();
  await refused('a text while the account exists', [clear(b.uid)], b.token);
  await refused('a mark while the account exists', [unmark(b.uid)], b.token);
  await allowed('everything in one batch', [
    deleteWrite('users/${b.uid}'),
    clear(b.uid),
    unmark(b.uid),
  ], b.token);

  final gone = await account(hasDocument: false);
  await refused('another text instead of an empty one', [
    updateWrite('reports/${gone.uid}-0', {'description': 'x'}),
  ], gone.token);
  for (final (field, value) in [
    ('type', 'pothole'),
    ('userId', seedResident2.uid),
    ('issueId', 'another'),
    ('photoId', 'another'),
  ]) {
    await refused('an empty text and another $field', [
      updateWrite('reports/${gone.uid}-0', {'description': '', field: value}),
    ], gone.token);
  }
  await refused('deleting the report itself', [
    deleteWrite('reports/${gone.uid}-0'),
  ], gone.token);
  await refused('deleting the issue', [
    deleteWrite('issues/$run-issue'),
  ], gone.token);
  await refused('lowering the number of reporters', [
    updateWrite('issues/$run-issue', {'reportersCount': 0}),
  ], gone.token);
  await refused('changing a mark', [
    updateWrite('users/${gone.uid}/seenIssues/${gone.uid}-0', {'day': 'x'}),
  ], gone.token);

  final c = await account();
  for (final (name, token) in [
    ('another resident', other),
    ('a deleted resident', gone.token),
    ('a worker', crew),
    ('a manager', manager),
    ('nobody', null),
  ]) {
    await refused('$name deletes the account', [
      deleteWrite('users/${c.uid}'),
    ], token);
    await refused('$name clears the text', [clear(c.uid)], token);
    await refused('$name deletes the mark', [unmark(c.uid)], token);
  }

  for (final (name, role, active) in [
    ('a worker', 'crew', null),
    ('a removed worker', 'crew', false),
    ('a manager', 'manager', null),
    ('a switched off resident', 'resident', false),
  ]) {
    final staff = await account(role: role, active: active);
    await refused('$name deletes the own account', [
      deleteWrite('users/${staff.uid}'),
    ], staff.token);
    await refused('$name deletes it with the texts', [
      deleteWrite('users/${staff.uid}'),
      clear(staff.uid),
    ], staff.token);
  }
  await refused('the seed worker deletes the own account', [
    deleteWrite('users/${seedCrew.uid}'),
  ], crew);
  await refused('the seed manager deletes the own account', [
    deleteWrite('users/${seedManager.uid}'),
  ], manager);

  // A broken deletion, then a new sign-in: a resident again, never more.
  _Write again(String role) => setWrite(
    'users/${gone.uid}',
    {'email': gone.email, 'role': role, 'language': 'he'},
    serverTimes: ['createdAt'],
  );
  for (final role in ['crew', 'manager']) {
    await refused('comes back as $role', [again(role)], gone.token);
  }
  await allowed('comes back as a resident', [again('resident')], gone.token);
  await refused('and the text is closed again', [clear(gone.uid)], gone.token);
  await allowed('and can delete once more', [
    deleteWrite('users/${gone.uid}'),
    clear(gone.uid),
    unmark(gone.uid),
  ], gone.token);

  await commit([for (final path in created) deleteWrite(path)], adminToken);
  stdout.writeln('\n${checks - failures} of $checks checks passed.');
  if (failures > 0) exit(1);
}
