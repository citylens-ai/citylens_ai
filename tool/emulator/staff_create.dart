import 'dart:io';

import 'emulator_api.dart';

// Runs the SF-21 test (adding a worker) on an Android emulator against the
// local Firebase emulators, with the rules of v0.2-week1 and with the new ones:
//
//   dart run tool/emulator/staff_create.dart [emulator-5554 [git revision]]
//
// It DELETES all data of the demo project, runs
// integration_test/staff_create_test.dart, and loads firestore.rules again.
// The old rules come from git (by default the tag v0.2-week1). The test
// switches between the two through a small server on this computer.

const int _rulesPort = 8085;

Future<void> main(List<String> arguments) async {
  final device = arguments.firstOrNull ?? 'emulator-5554';
  final revision = arguments.elementAtOrNull(1) ?? 'v0.2-week1';
  // "emulator-<port>" is the serial of an Android emulator, never of a phone.
  if (!RegExp(r'^emulator-\d+$').hasMatch(device)) {
    stderr.writeln('REFUSED: "$device" is not an Android emulator.');
    exitCode = 2;
    return;
  }
  final old = await Process.run('git', ['show', '$revision:firestore.rules']);
  if (old.exitCode != 0) {
    stderr.writeln('No firestore.rules in $revision: ${old.stderr}');
    exitCode = 2;
    return;
  }
  await requireEmulator();
  final folder = await Directory.systemTemp.createTemp('citylens_rules');
  final oldRules = File('${folder.path}/old.rules');
  await oldRules.writeAsString(old.stdout as String);
  final server = await HttpServer.bind(
    InternetAddress.loopbackIPv4,
    _rulesPort,
  );
  server.listen((request) async {
    final file = switch (request.uri.path) {
      '/old' => oldRules.path,
      '/new' => 'firestore.rules',
      _ => null,
    };
    try {
      if (file == null) throw StateError('Unknown rules');
      await loadRules(file);
      stdout.writeln('Rules: ${request.uri.path}');
    } catch (e) {
      request.response
        ..statusCode = HttpStatus.internalServerError
        ..write(e);
    }
    await request.response.close();
  });
  try {
    await resetEmulator();
    final test = await Process.start(
      'flutter',
      [
        'test',
        'integration_test/staff_create_test.dart',
        '-d',
        device,
        '--dart-define=USE_FIREBASE_EMULATOR=true',
      ],
      runInShell: true, // flutter is flutter.bat on Windows
      mode: ProcessStartMode.inheritStdio,
    );
    exitCode = await test.exitCode;
  } finally {
    await server.close(force: true);
    await folder.delete(recursive: true);
    await loadRules('firestore.rules');
    await resetEmulator();
    stdout.writeln('Loaded firestore.rules again and deleted the test data.');
  }
}
