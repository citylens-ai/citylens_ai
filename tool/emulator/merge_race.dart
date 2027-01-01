import 'dart:io';

import 'emulator_api.dart';

// Runs the SF-9 race test on an Android emulator against the local Firebase
// emulators:
//
//   dart run tool/emulator/merge_race.dart [emulator-5554 [rules file [test]]]
//
// It DELETES all data of the demo project, loads the rules into the running
// Firestore emulator (by default firestore.rules; pass another file to test a
// draft), runs integration_test/merge_race_test.dart (or another test, for
// example integration_test/seen_issue_test.dart of SF-22), and loads
// firestore.rules again.

Future<void> main(List<String> arguments) async {
  final device = arguments.firstOrNull ?? 'emulator-5554';
  final rules = arguments.elementAtOrNull(1) ?? 'firestore.rules';
  final file =
      arguments.elementAtOrNull(2) ?? 'integration_test/merge_race_test.dart';
  // "emulator-<port>" is the serial of an Android emulator, never of a phone.
  if (!RegExp(r'^emulator-\d+$').hasMatch(device)) {
    stderr.writeln('REFUSED: "$device" is not an Android emulator.');
    exitCode = 2;
    return;
  }
  await requireEmulator();
  await resetEmulator();
  await loadRules(rules);
  stdout.writeln('Testing with $rules.');
  try {
    final test = await Process.start(
      'flutter',
      ['test', file, '-d', device, '--dart-define=USE_FIREBASE_EMULATOR=true'],
      runInShell: true, // flutter is flutter.bat on Windows
      mode: ProcessStartMode.inheritStdio,
    );
    exitCode = await test.exitCode;
  } finally {
    await loadRules('firestore.rules');
    await resetEmulator();
    stdout.writeln('Loaded firestore.rules again and deleted the test data.');
  }
}
