import 'dart:io';

import 'emulator_api.dart';

// Loads security rules into the running LOCAL Firestore emulator:
//
//   dart run tool/emulator/load_rules.dart [rules file]
//
// The default is firestore.rules. Another file is for trying a draft; a
// restart of the emulator loads firestore.rules again.

Future<void> main(List<String> arguments) async {
  if (arguments.length > 1) {
    stderr.writeln('Usage: load_rules.dart [rules file]');
    exitCode = 2;
    return;
  }
  final file = arguments.firstOrNull ?? 'firestore.rules';
  await requireEmulator();
  await loadRules(file);
  stdout.writeln('The emulator now uses $file.');
}
