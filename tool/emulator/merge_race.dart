import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'emulator_api.dart';

// Runs the SF-9 race test on an Android emulator against the local Firebase
// emulators:
//
//   dart run tool/emulator/merge_race.dart [emulator-5554]
//
// It DELETES all data of the demo project, loads the test-only rules of
// merge_race.rules into the running Firestore emulator, runs
// integration_test/merge_race_test.dart, and loads firestore.rules again.

const String _rulesUrl =
    'http://$host:$firestorePort/emulator/v1/projects/$projectId:securityRules';

Future<void> main(List<String> arguments) async {
  final device = arguments.isEmpty ? 'emulator-5554' : arguments.single;
  // "emulator-<port>" is the serial of an Android emulator, never of a phone.
  if (!RegExp(r'^emulator-\d+$').hasMatch(device)) {
    stderr.writeln('REFUSED: "$device" is not an Android emulator.');
    exitCode = 2;
    return;
  }
  await requireEmulator();
  await resetEmulator();
  await _loadRules('tool/emulator/merge_race.rules');
  try {
    final test = await Process.start(
      'flutter',
      [
        'test',
        'integration_test/merge_race_test.dart',
        '-d',
        device,
        '--dart-define=USE_FIREBASE_EMULATOR=true',
      ],
      runInShell: true, // flutter is flutter.bat on Windows
      mode: ProcessStartMode.inheritStdio,
    );
    exitCode = await test.exitCode;
  } finally {
    await _loadRules('firestore.rules');
    await resetEmulator();
    stdout.writeln('Loaded firestore.rules again and deleted the test data.');
  }
}

Future<void> _loadRules(String path) async {
  final response = await http.put(
    Uri.parse(_rulesUrl),
    headers: {'Content-Type': 'application/json'},
    body: jsonEncode({
      'rules': {
        'files': [
          {'name': path, 'content': File(path).readAsStringSync()},
        ],
      },
    }),
  );
  if (response.statusCode != 200) {
    throw StateError('Rules $path were not loaded: ${response.body}');
  }
}
