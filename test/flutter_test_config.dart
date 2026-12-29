import 'dart:async';

import 'package:citylens_ai/features/auth/chosen_role.dart';
import 'package:citylens_ai/features/auth/user_role.dart';
import 'package:flutter_test/flutter_test.dart';

/// Flutter runs this around every test file of this folder. Each test starts
/// like a returning user who picked "resident", so the app opens on S-1. The
/// tests of S-0 set [chosenRole] to null (role_selection_test.dart).
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(() => chosenRole.value = UserRole.resident);
  await testMain();
}
