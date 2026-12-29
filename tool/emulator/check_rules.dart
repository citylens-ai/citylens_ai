// Checks firestore.rules on the LOCAL emulators, signed in as the seeded
// users (not as administrator). Run it after seed.dart:
//
//   dart run tool/emulator/check_rules.dart
//
// It adds one report of the resident; seed again to remove it.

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

  var failures = 0;
  void result(String name, bool ok, String detail) {
    if (!ok) failures++;
    stdout.writeln('${ok ? 'ok  ' : 'FAIL'}  $name: $detail');
  }

  Future<void> allowed(String name, Future<Object?> Function() action) async {
    try {
      await action();
      result(name, true, 'allowed');
    } on EmulatorException catch (e) {
      result(name, false, 'expected allowed, got $e');
    }
  }

  // Only a real "permission denied" counts, not any other error.
  Future<void> denied(String name, Future<Object?> Function() action) async {
    try {
      await action();
      result(name, false, 'expected denied, but it was allowed');
    } on EmulatorException catch (e) {
      result(name, e.isPermissionDenied, 'denied (HTTP ${e.statusCode})');
    }
  }

  final resident = await signIn(seedResident.email, seedPassword);
  final crew = await signIn(seedCrew.email, seedPassword);
  final manager = await signIn(seedManager.email, seedPassword);

  final documents = buildSeedDocuments(DateTime.now());
  Map<String, Object?> seeded(String path) =>
      documents.firstWhere((document) => document.path == path).data;

  // The same three-document batch the app sends (FirestoreReportRepository).
  final id = 'check-${DateTime.now().millisecondsSinceEpoch}';
  final links = {'issueId': id, 'photoId': '$id-photo'};
  List<Map<String, Object?>> report({required int severity}) => [
    setWrite(
      'photos/$id-photo',
      {
        ...seeded('photos/seed-dup-base-photo')..remove('takenAt'),
        'issueId': id,
      },
      serverTimes: ['takenAt'],
    ),
    setWrite(
      'issues/$id',
      {
        ...seeded('issues/seed-dup-base')..remove('createdAt'),
        'severity': severity,
        'photoId': '$id-photo',
      },
      serverTimes: ['createdAt'],
    ),
    setWrite(
      'reports/$id',
      {
        ...seeded('reports/seed-dup-base-report')..remove('createdAt'),
        ...links,
      },
      serverTimes: ['createdAt'],
    ),
  ];
  Map<String, Object?> urgent(bool value) =>
      updateWrite('issues/seed-light', {'isUrgent': value});

  await allowed(
    'resident reads an issue',
    () => getDocument('issues/seed-dup-base', resident),
  );
  await allowed(
    'resident sends a report (photo + issue + report)',
    () => commit(report(severity: 3), resident),
  );
  await allowed(
    'manager marks an issue urgent',
    () => commit([urgent(true)], manager),
  );
  await allowed(
    'manager cancels urgent',
    () => commit([urgent(false)], manager),
  );

  await denied(
    'resident makes themselves a manager',
    () => commit([
      updateWrite('users/${seedResident.uid}', {'role': 'manager'}),
    ], resident),
  );
  await denied(
    'resident reads who closed an issue',
    () => getDocument('issueClosures/seed-dup-fixed', resident),
  );
  await denied(
    'resident reads another user',
    () => getDocument('users/${seedCrew.uid}', resident),
  );
  await denied(
    'crew marks an issue urgent',
    () => commit([urgent(true)], crew),
  );

  // SF-5 (FR-20): S-5 reads the texts of the reports of one issue.
  Future<Object?> reportsOf(String issueId, String? token) =>
      queryCollection('reports', token, field: 'issueId', value: issueId);
  for (final (name, token) in [('crew', crew), ('manager', manager)]) {
    await allowed('$name reads the reports of an issue', () async {
      final answer = await reportsOf('seed-dup-base', token);
      final found = (answer as List).where((row) => row['document'] != null);
      if (found.isEmpty) throw StateError('The query found no report.');
      return answer;
    });
  }
  await denied(
    'resident reads the reports of an issue',
    () => reportsOf('seed-dup-base', resident),
  );
  await denied(
    'not signed in, reads the reports of an issue',
    () => reportsOf('seed-dup-base', null),
  );

  final file = File('firestore.rules').readAsStringSync();
  String normalized(String text) => text.replaceAll('\r\n', '\n').trim();
  result(
    'emulator uses firestore.rules',
    normalized(await loadedRules()) == normalized(file),
    'compared the loaded rules with the file',
  );

  stdout.writeln(failures == 0 ? 'All checks passed.' : '$failures failed.');
  exit(failures == 0 ? 0 : 1);
}
