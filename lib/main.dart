import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import 'features/appearance/appearance_controller.dart';
import 'features/report/classification_service.dart';
import 'app.dart';
import 'app_check.dart';
import 'features/auth/chosen_role.dart';
import 'features/auth/firebase_auth_repository.dart';
import 'data/firestore_issue_repository.dart';
import 'features/google_sign_in/emulator_google_accounts.dart';
import 'features/google_sign_in/google_accounts.dart';
import 'features/close_task/repair_checker.dart';
import 'features/coverage/coverage_repository.dart';
import 'features/coverage/firestore_coverage_repository.dart';
import 'features/delete_account/phone_cleanup.dart';
import 'features/drive_mode/daily_photo_limit.dart';
import 'features/drive_mode/drive_camera.dart';
import 'features/drive_mode/drive_config.dart';
import 'features/drive_mode/drive_positions.dart';
import 'features/drive_mode/drive_services.dart';
import 'features/drive_mode/drive_store.dart';
import 'features/drive_mode/findings_box.dart';
import 'features/drive_mode/screen_awake.dart';
import 'features/report/firestore_report_repository.dart';
import 'features/report/report_repository.dart';
import 'features/report/safe_report_repository.dart';
import 'media/leftover_photos.dart';
import 'media/on_device_photo_processor.dart';
import 'firebase/default_firebase.dart';
import 'firebase/emulator_config.dart';
import 'firebase/emulator_firebase.dart';
import 'features/village_map/firestore_seen_repository.dart';
import 'features/shift_start/shift_store.dart';
import 'features/staff/firebase_staff_repository.dart';
import 'features/task_problems/firestore_task_problem_repository.dart';
import 'features/report/emulator_classification.dart';
import 'widgets/emulator_banner.dart';
import 'widgets/startup_error_screen.dart';
import 'locale_controller.dart';
import 'features/priority/places_source.dart';
import 'features/priority/priority_context.dart';
import 'features/priority/rain_source.dart';

/// Drive mode (SF-12), only in a build with the flag.
DriveServices _driveServices({
  required ReportRepository reports,
  required CoverageRepository coverage,
  required bool isEmulator,
}) => DriveServices(
  newCamera: PhoneDriveCamera.new,
  positions: const GeolocatorDrivePositions(),
  photoProcessor: OnDevicePhotoProcessor(
    blurLongSide: blurLongSide,
    savedLongSide: savedLongSide,
  ),
  coverage: coverage,
  dailyLimit: DailyPhotoLimit(),
  keepScreenOn: keepScreenOn,
  findings: FindingsBox(
    // One call per photo. Nobody waits for the answer, so it may take longer
    // than for a resident.
    classifier: GeminiClassificationService(
      modelCall: isEmulator ? fakeEmulatorDriveCall() : null,
      maxCalls: 1,
      totalTimeout: const Duration(seconds: 20),
    ),
    reports: reports,
    store: const DriveFileStore(),
  ),
);

Future<void> _deleteDrivePhotos() async {
  try {
    await const DriveFileStore().deleteOthers(null);
  } catch (e) {
    debugPrint('Old drive photos were not deleted: $e');
  }
}

Future<void> main() async {
  // Needed before any plugin call that happens before runApp.
  WidgetsFlutterBinding.ensureInitialized();
  // Before anything touches Firebase. Null in every normal build.
  final problem = emulatorFlagProblem();
  if (problem != null) {
    runApp(StartupErrorScreen(message: problem));
    throw StateError(problem); // also in the log
  }
  // Local development only (docs/dev/firebase-emulator.md). Null in every
  // normal build: then the repositories use the real project, as always.
  final emulator = useFirebaseEmulator ? await connectToEmulators() : null;
  if (emulator == null) {
    // Connects to our Firebase project (settings from `flutterfire configure`).
    await initializeDefaultFirebase();
    // Before any AI call: Firebase AI Logic refuses requests without a valid
    // App Check token (enforced in the console).
    await activateAppCheck();
  }
  // Originals that a killed app left behind (FR-23). Not awaited: the first
  // frame does not depend on it, and no camera can be open yet.
  unawaited(deleteLeftoverPhotos());
  // Drive photos that a build with drive mode left on this phone (FR-87).
  if (!driveModeFlag) unawaited(_deleteDrivePhotos());
  // The last language chosen on this device (FR-2), so the first frame is
  // already in that language.
  await loadSavedLanguage();
  // Light or dark (FR-66), so the first frame has the right colors.
  await loadSavedAppearance();
  // S-0 or straight to the login screen (FR-70).
  await loadChosenRole();
  final FirebaseFirestore firestore = emulator?.firestore ?? defaultFirestore();
  final phoneCleanup = PhoneCleanup(
    clearDatabase: () async {
      await firestore.terminate();
      await firestore.clearPersistence();
    },
    deletePhotos: deleteLeftoverPhotos,
  );
  // An account was deleted and the app was closed before the phone was clean.
  // Before anything reads Firestore.
  await phoneCleanup.resume((emulator?.auth ?? defaultAuth()).currentUser?.uid);
  // Keeps a copy on the phone until each report is safe (SF-9, NFR-12).
  final reports = SafeReportRepository(
    FirestoreReportRepository(emulator?.firestore)
      ..currentUserId = () =>
          (emulator?.auth ?? defaultAuth()).currentUser?.uid,
  );
  final coverage = FirestoreCoverageRepository(firestore);
  final app = CityLensApp(
    authRepository: FirebaseAuthRepository(
      auth: emulator?.auth,
      firestore: emulator?.firestore,
      // SF-18: off unless the build has the flag. The emulators never use the
      // real Google.
      google: !isGoogleSignInOn()
          ? null
          : emulator == null
          ? PluginGoogleAccounts()
          : EmulatorGoogleAccounts(),
    ),
    issueRepository: FirestoreIssueRepository(emulator?.firestore),
    photoProcessor: OnDevicePhotoProcessor(),
    // AI Logic has no emulator: emulator mode uses a fixed, labelled answer.
    classificationService: GeminiClassificationService(
      modelCall: emulator == null ? null : fakeEmulatorModelCall,
    ),
    reportRepository: reports,
    drive: driveModeFlag
        ? _driveServices(
            reports: reports,
            coverage: coverage,
            isEmulator: emulator != null,
          )
        : null,
    coverage: coverage,
    repairChecker: RepairChecker(
      modelCall: emulator == null ? null : fakeEmulatorRepairCall(),
    ),
    taskProblems: FirestoreTaskProblemRepository(firestore),
    phoneCleanup: phoneCleanup,
    shiftStore: const ShiftStore(),
    seenRepository: FirestoreSeenRepository(firestore),
    // SF-21: a new account is made in a second Firebase app, next to this one.
    staffRepository: FirebaseStaffRepository(
      firestore: firestore,
      managerId: () => (emulator?.auth ?? defaultAuth()).currentUser?.uid,
      openSecondAuth: emulator == null
          ? openSecondAuth
          : openSecondEmulatorAuth,
    ),
    // SF-3: free services, loaded only on crew and manager screens.
    priorityContext: PriorityContext(
      places: OverpassPlacesSource(),
      rain: OpenMeteoRainSource(),
    ),
    // FR-65: before an automatic sign-out, the reports saved offline are sent.
    sendWaitingReports: firestore.waitForPendingWrites,
  );
  runApp(emulator == null ? app : EmulatorBanner(child: app));
}
