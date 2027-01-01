// Checks the rules of SF-15 (the coverage map) on the LOCAL emulators. Run it
// after seed.dart:
//
//   dart run tool/emulator/check_coverage_rules.dart
//
// It uses its own cells, far from every village, and deletes them at the end.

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

  const cell = 's000000';
  const path = 'coverageCells/$cell';
  final old = DateTime.now().subtract(const Duration(days: 20));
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

  Map<String, Object?> scan(
    String id, [
    Map<String, Object?> more = const {},
  ]) => setWrite('coverageCells/$id', more, serverTimes: ['lastScannedAt']);
  Future<void> reset() => commit([
    setWrite(path, {'lastScannedAt': old}),
  ], adminToken);
  Future<void> remove() => commit([deleteWrite(path)], adminToken);

  for (final (name, token, ok) in [
    ('crew', crew, true),
    ('a manager', manager, true),
    ('a resident', resident, false),
    ('nobody', null, false),
  ]) {
    await remove();
    await check(
      '$name saves a new area',
      ok,
      () => commit([scan(cell)], token),
    );
    await reset();
    await check('$name saves it again', ok, () => commit([scan(cell)], token));
  }

  stdout.writeln('--- a worker who was switched off');
  final crewPath = 'users/${seedCrew.uid}';
  await commit([
    updateWrite(crewPath, {'active': false}),
  ], adminToken);
  try {
    await check('saves an area', false, () => commit([scan(cell)], crew));
  } finally {
    await commit([
      updateWrite(crewPath, {'active': true}),
    ], adminToken);
  }

  stdout.writeln('--- only the time of the server');
  for (final (name, time) in [
    ('the time of the phone', DateTime.now()),
    ('an older time', old.subtract(const Duration(days: 1))),
    ('a time in the future', DateTime.now().add(const Duration(days: 1))),
  ]) {
    for (final isNew in [true, false]) {
      await (isNew ? remove() : reset());
      await check(
        '$name, ${isNew ? 'new' : 'existing'} area',
        false,
        () => commit([
          setWrite(path, {'lastScannedAt': time}),
        ], crew),
      );
    }
  }

  stdout.writeln('--- nothing else');
  for (final (name, more) in <(String, Map<String, Object?>)>[
    ('the worker', {'userId': seedCrew.uid}),
    ('the place', {'lat': 32.7}),
    ('the drive', {'sessionId': 'x'}),
  ]) {
    await reset();
    await check('with $name', false, () => commit([scan(cell, more)], crew));
  }
  await check(
    'without a time',
    false,
    () => commit([setWrite(path, {})], crew),
  );
  for (final id in ['s00000', 's0000000', 's00000a', 'S000000', 'worker1']) {
    await check('the id $id', false, () => commit([scan(id)], crew));
  }
  for (final (name, token) in [('crew', crew), ('a manager', manager)]) {
    await check(
      '$name deletes an area',
      false,
      () => commit([deleteWrite(path)], token),
    );
  }

  stdout.writeln('--- reading');
  for (final (name, token, ok) in [
    ('a manager', manager, true),
    ('crew', crew, false),
    ('a resident', resident, false),
    ('nobody', null, false),
  ]) {
    await check('$name: one area', ok, () => getDocument(path, token));
    await check(
      '$name: all',
      ok,
      () => queryCollection('coverageCells', token),
    );
  }

  stdout.writeln('--- a whole drive in one write');
  const digits = '0123456789bcdefghjkmnpqrstuvwxyz';
  final many = [
    for (var i = 0; i < 400; i++) 's0000${digits[i ~/ 32]}${digits[i % 32]}',
  ];
  await check(
    '400 areas',
    true,
    () => commit([for (final id in many) scan(id)], crew),
  );
  await commit([
    for (final id in {...many, cell}) deleteWrite('coverageCells/$id'),
  ], adminToken);

  stdout.writeln('${checks - failures} of $checks checks passed.');
  exit(failures == 0 ? 0 : 1);
}
