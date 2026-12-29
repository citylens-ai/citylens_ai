// Fills the LOCAL Firebase emulators with test data:
//
//   dart run tool/emulator/seed.dart            reset, then seed
//   dart run tool/emulator/seed.dart --reset    only delete everything
//
// It refuses to run unless the emulators run on this computer with the demo
// project. The documents are written as administrator, so the security rules
// are BYPASSED (the app cannot create crew, manager or old issues itself).
// Use check_rules.dart to test the rules.

import 'dart:io';

import 'emulator_api.dart';
import 'seed_data.dart';

Future<void> main(List<String> arguments) async {
  if (arguments.any((argument) => argument != '--reset')) {
    stderr.writeln('Usage: dart run tool/emulator/seed.dart [--reset]');
    exit(64);
  }
  try {
    await requireEmulator();
  } on StateError catch (e) {
    stderr.writeln(e.message);
    exit(1);
  }

  await resetEmulator();
  stdout.writeln('Deleted all accounts and documents of $projectId.');
  if (arguments.contains('--reset')) return;

  for (final user in seedUsers) {
    await createAccount(
      uid: user.uid,
      email: user.email,
      password: seedPassword,
    );
  }
  final documents = buildSeedDocuments(DateTime.now());
  await commit([
    for (final document in documents) setWrite(document.path, document.data),
  ], adminToken);

  stdout.writeln(
    'Seeded ${seedUsers.length} accounts and ${documents.length} documents.',
  );
  for (final user in seedUsers) {
    stdout.writeln('  ${user.role.padRight(9)}${user.email}');
  }
  stdout.writeln('Password for all: seedPassword in seed_data.dart');
}
