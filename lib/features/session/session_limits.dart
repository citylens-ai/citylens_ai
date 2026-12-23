import '../../firebase/emulator_config.dart';

/// After this many days in a row without using the app, the user must log in
/// again (FR-65).
const int inactivityDays = 14;

/// How long an automatic sign-out waits for reports that are still on the
/// phone. The rest stays on the phone (see docs, SF-11).
const Duration sendWaitingLimit = Duration(seconds: 10);

/// `--dart-define=SESSION_TEST_SECONDS=30`: a short limit for a manual check.
const int _testSeconds = int.fromEnvironment('SESSION_TEST_SECONDS');

/// The limit in use. The short one works only with the local emulators, so no
/// build that reaches the real project can have it.
const Duration inactivityLimit = useFirebaseEmulator && _testSeconds > 0
    ? Duration(seconds: _testSeconds)
    : Duration(days: inactivityDays);
