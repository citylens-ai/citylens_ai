import 'dart:io';

import 'emulator_api.dart';

// Chooses the rules of the running LOCAL Firestore emulator:
//
//   dart run tool/emulator/load_rules.dart merge   test-only rules with SF-9
//   dart run tool/emulator/load_rules.dart real    firestore.rules
//
// Until firestore.rules has the SF-9 parts, a report from the app is saved
// only with "merge". A restart of the emulator loads firestore.rules again.

const Map<String, String> _files = {
  'merge': 'tool/emulator/merge_race.rules',
  'real': 'firestore.rules',
};

Future<void> main(List<String> arguments) async {
  final file = _files[arguments.firstOrNull];
  if (file == null || arguments.length != 1) {
    stderr.writeln('Usage: load_rules.dart merge|real');
    exitCode = 2;
    return;
  }
  await requireEmulator();
  await loadRules(file);
  stdout.writeln('The emulator now uses $file.');
}
