// Checks the rules of SF-24 (the answer of the AI in the closure) on the LOCAL
// emulators. Run it after seed.dart:
//
//   dart run tool/emulator/check_repair_rules.dart
//
// It creates its own issues as administrator and deletes them at the end.

import 'dart:io';
import 'dart:typed_data';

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

  final fields = buildSeedDocuments(DateTime.now())
      .firstWhere((document) => document.path == 'issues/seed-dup-base')
      .data;
  final run = 'repair-${DateTime.now().millisecondsSinceEpoch}';
  final created = <String>[];
  var next = 0, checks = 0, failures = 0;

  Future<String> answerOf(Future<void> Function() action) async {
    try {
      await action();
      return 'allowed';
    } on EmulatorException catch (e) {
      return e.isPermissionDenied ? 'denied' : 'unexpected error $e';
    }
  }

  void result(String name, bool allowed, String answer) {
    checks++;
    final ok = answer == (allowed ? 'allowed' : 'denied');
    if (!ok) failures++;
    stdout.writeln('${ok ? 'ok  ' : 'FAIL'}  $answer: $name');
  }

  /// Closes a new issue like the app, with [closure] in the closure and
  /// [issue] in the issue. Returns its id.
  Future<String> close(
    String name,
    bool allowed, {
    Map<String, Object?> closure = const {},
    Map<String, Object?> issue = const {},
    String? token,
    String? uid,
  }) async {
    final id = '$run-${next++}';
    final by = uid ?? seedCrew.uid;
    await commit([
      setWrite('issues/$id', {...fields, 'status': 'received'}),
    ], adminToken);
    created.addAll(['issues/$id', 'photos/$id-after', 'issueClosures/$id']);
    final answer = await answerOf(
      () => commit([
        setWrite(
          'photos/$id-after',
          {
            'issueId': id,
            'takenBy': by,
            'kind': 'after',
            'jpeg': Uint8List(10),
          },
          serverTimes: ['takenAt'],
        ),
        {
          ...updateWrite('issues/$id', {
            'status': 'fixed',
            'verificationResult': 'not_verified',
            ...issue,
          }),
          'updateTransforms': [
            {'fieldPath': 'closedAt', 'setToServerValue': 'REQUEST_TIME'},
          ],
        },
        setWrite(
          'issueClosures/$id',
          {'issueId': id, 'closedBy': by, ...closure},
          serverTimes: ['closedAt'],
        ),
      ], token ?? crew),
    );
    final saved = await getDocument('issues/$id', adminToken) as Map;
    final status = ((saved['fields'] as Map)['status'] as Map)['stringValue'];
    result(
      name,
      allowed,
      (status == 'fixed') == (answer == 'allowed') ? answer : '$answer/$status',
    );
    return id;
  }

  Map<String, Object?> check(
    Object? answer, {
    Object? confidence = 0.8,
    Object? reason,
  }) => {
    'verificationResult': ?answer,
    'verificationConfidence': ?confidence,
    'closeReason': ?reason,
  };

  stdout.writeln('--- must be allowed');
  await close('v0.1 and v0.2, and no answer of the AI', true);
  await close('fixed', true, closure: check('fixed'));
  await close('confidence 1', true, closure: check('fixed', confidence: 1));
  for (final reason in [
    'not_visible',
    'temporary',
    'wrong_original',
    'other',
    'new_photo_unchecked',
  ]) {
    await close(
      'not fixed, $reason',
      true,
      closure: check('not_fixed', reason: reason),
    );
  }
  final saved = await close(
    'not sure, without a confidence',
    true,
    closure: check('unsure', confidence: null, reason: 'other'),
  );
  await close(
    'a manager',
    true,
    closure: check('fixed'),
    token: manager,
    uid: seedManager.uid,
  );

  stdout.writeln('--- must be denied');
  for (final (name, closure) in [
    ('not fixed without a reason', check('not_fixed')),
    ('not sure without a reason', check('unsure')),
    ('fixed with a reason', check('fixed', reason: 'other')),
    ('another result', check('not_verified')),
    ('a free text as reason', check('not_fixed', reason: 'TEST')),
    (
      'a reason without a result',
      check(null, confidence: null, reason: 'other'),
    ),
    ('a confidence without a result', check(null)),
    ('confidence 1.1', check('fixed', confidence: 1.1)),
    ('confidence -0.1', check('fixed', confidence: -0.1)),
    ('a text as confidence', check('fixed', confidence: 'high')),
    ('another field', {...check('fixed'), 'note': 'TEST'}),
  ]) {
    await close(name, false, closure: closure);
  }
  for (final (field, value) in [
    ('verificationResult', 'not_fixed'),
    ('verificationConfidence', 0.8),
    ('closeReason', 'other'),
  ]) {
    await close(
      '"$field" in the issue, which residents read',
      false,
      closure: check('fixed'),
      issue: {field: value},
    );
  }
  await close(
    'a resident',
    false,
    closure: check('fixed'),
    token: resident,
    uid: seedResident.uid,
  );

  stdout.writeln('--- the saved answer');
  final path = 'issueClosures/$saved';
  for (final (name, token, ok) in [
    ('crew reads it', crew, true),
    ('a manager reads it', manager, true),
    ('a resident reads it', resident, false),
    ('nobody signed in reads it', null, false),
  ]) {
    result(name, ok, await answerOf(() => getDocument(path, token)));
  }
  result(
    'a resident lists the closures',
    false,
    await answerOf(() => queryCollection('issueClosures', resident)),
  );
  for (final (name, token) in [('crew', crew), ('a manager', manager)]) {
    result(
      '$name changes it afterwards',
      false,
      await answerOf(
        () => commit([
          updateWrite(path, {'closeReason': 'temporary'}),
        ], token),
      ),
    );
  }

  await commit([for (final path in created) deleteWrite(path)], adminToken);
  stdout.writeln('${checks - failures} of $checks checks passed.');
  exit(failures == 0 ? 0 : 1);
}
