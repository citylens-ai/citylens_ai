// S-3 drive mode and S-4 review of the findings (SF-12), on phones of
// different sizes, in the three languages, light and dark.

import 'dart:typed_data';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/drive_mode/drive_camera.dart';
import 'package:citylens_ai/features/drive_mode/drive_finding.dart';
import 'package:citylens_ai/features/drive_mode/drive_mode_screen.dart';
import 'package:citylens_ai/features/drive_mode/findings_screen.dart';
import 'package:citylens_ai/features/report/classification.dart';
import 'package:citylens_ai/features/report/location_picker_screen.dart';
import 'package:citylens_ai/features/report/report_repository.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/location/location_service.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/widgets/plain_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fakes/fake_drive.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/map_cache.dart';
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show goBack, tapText;

final Uint8List _jpeg = img.encodeJpg(img.Image(width: 96, height: 54));

late DriveRig rig;
late AppLocalizations l10n;
late FakeLocationService location;

/// The app with drive mode, on S-2, signed in as crew.
Future<void> openRoute(
  WidgetTester tester, {
  String language = 'en',
  Size size = const Size(360, 780),
  double textScale = 1,
  ThemeMode mode = ThemeMode.light,
  int maxPhotos = 150,
  DriveCameraProblem? cameraProblem,
}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  addTearDown(() => appAppearance.value = ThemeMode.system);
  appAppearance.value = mode;
  setAppLanguage(language);
  l10n = lookupAppLocalizations(Locale(language));

  rig = DriveRig(maxPhotos: maxPhotos)..box.onUserChanged(null);
  rig.processor.result = _jpeg;
  rig.camera.problem = cameraProblem;
  location = FakeLocationService();
  final auth = FakeAuthRepository();
  await auth.signIn(
    email: 'crew@test.com',
    password: FakeAuthRepository.testPassword,
    language: language,
  );
  await tester.pumpWidget(
    CityLensApp(
      authRepository: auth,
      issueRepository: rig.issues,
      photoProcessor: rig.processor,
      reportRepository: rig.reports,
      locationService: location,
      drive: rig.services,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> startDrive(WidgetTester tester) async {
  await tester.tap(find.text(l10n.startDrive));
  await tester.pumpAndSettle();
  expect(find.byType(DriveModeScreen), findsOneWidget);
}

Future<void> capture(WidgetTester tester) async {
  rig.stand();
  await tester.pumpAndSettle();
  await tester.tap(find.text(l10n.captureNow));
  await tester.pumpAndSettle();
}

Future<void> endDrive(WidgetTester tester) async {
  await tester.tap(find.text(l10n.endDrive));
  await tester.pumpAndSettle();
  await tester.tap(find.text(l10n.endDrive).last);
  await tester.pumpAndSettle();
  expect(find.byType(FindingsScreen), findsOneWidget);
}

/// Opens S-4 with a finding for each answer.
Future<void> review(
  WidgetTester tester,
  List<ClassificationOutcome> answers, {
  double accuracy = 5,
}) async {
  rig.ai.answers.addAll(answers);
  for (final _ in answers) {
    rig.box.add(
      DrivePhoto(
        jpeg: _jpeg,
        takenAt: rig.now,
        point: DriveRig.place,
        accuracyMeters: accuracy,
      ),
    );
  }
  await tester.pumpAndSettle();
  await tester.tap(find.text(l10n.findingsWaiting(answers.length)));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    mockMapCache();
    await loadPhoneFonts();
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final language in ['he', 'ar', 'en']) {
    for (final (name, size) in [
      ('small phone', const Size(320, 568)),
      ('phone on its side', const Size(640, 360)),
    ]) {
      testWidgets('S-3 and S-4 fit, $language, $name, 130% text', (
        tester,
      ) async {
        await openRoute(tester, language: language, size: size, textScale: 1.3);
        await startDrive(tester);
        final button = find.text(l10n.captureNow);
        for (final reason in [l10n.driveNoSignal, l10n.driveMoving]) {
          expect(find.text(reason), findsOneWidget);
          expect(button, findsNothing);
          rig.move();
          await tester.pumpAndSettle();
        }
        await capture(tester);
        expect(find.text(l10n.driveCounters(1, 1)), findsOneWidget);
        expect(find.text(l10n.driveFound), findsOneWidget);
        // A third of the screen at least (FR-16).
        final area = tester.getSize(
          find.ancestor(of: button, matching: find.byType(FilledButton)),
        );
        expect(area.height, greaterThanOrEqualTo(size.height / 3));

        await endDrive(tester);
        expect(find.text(l10n.detectionCounter(1, 1)), findsOneWidget);
        await tapText(tester, l10n.correctFinding);
        await tapText(tester, '5');
        await tapText(tester, l10n.saveChanges);
        expect(rig.box.findings.single.severity, 5);
        await tapText(tester, l10n.findingsKept(7));
        await tapText(tester, l10n.approve);
        expect(rig.reports.writes, 1);
      });
    }
  }

  testWidgets('ending the drive asks first, also with Back (FR-32)', (
    tester,
  ) async {
    await openRoute(tester);
    await startDrive(tester);
    final header = find.widgetWithText(PlainHeader, l10n.driveModeTitle);
    Future<void> cancel() async {
      expect(find.text(l10n.endDriveTitle), findsOneWidget);
      await tester.tap(find.text(l10n.cancel));
      await tester.pumpAndSettle();
      expect(header, findsOneWidget);
      expect(rig.camera.isOpen, isTrue);
    }

    await tester.tap(find.text(l10n.endDrive));
    await tester.pumpAndSettle();
    await cancel();
    await goBack(tester); // the arrow
    await cancel();
    await tester.binding.handlePopRoute(); // the system gesture
    await tester.pumpAndSettle();
    await cancel();

    await endDrive(tester);
    expect(rig.camera.isOpen, isFalse);
    expect(rig.positions.isWatched, isFalse);
    await tester.tap(find.text(l10n.finishAndReturn));
    await tester.pumpAndSettle();
    expect(find.text(l10n.startDrive), findsOneWidget);
  });

  testWidgets('the camera picture shows only while standing', (tester) async {
    await openRoute(tester);
    await startDrive(tester);
    const preview = Key('preview');
    expect(find.byKey(preview), findsNothing);
    rig.stand();
    await tester.pumpAndSettle();
    expect(find.byKey(preview), findsOneWidget);
    rig.move();
    await tester.pumpAndSettle();
    expect(find.byKey(preview), findsNothing);
  });

  testWidgets('no permission: the phone settings', (tester) async {
    await openRoute(tester, cameraProblem: DriveCameraProblem.noPermission);
    await startDrive(tester);
    expect(find.text(l10n.cameraPermissionDenied), findsOneWidget);
    await tester.tap(find.text(l10n.openSettings));
    expect(location.appSettingsOpened, 1);

    // Back from the settings, with the camera allowed but no location.
    rig.camera.problem = null;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    rig.positions.fail(
      const LocationException(LocationFailure.serviceDisabled),
    );
    await tester.pumpAndSettle();
    expect(find.text(l10n.driveLocationOff), findsOneWidget);
    await tester.tap(find.text(l10n.openSettings));
    expect(location.locationSettingsOpened, 1);

    // Turned on again: the drive goes on without a tap (US-44).
    final watched = rig.positions.watched;
    await tester.pump(const Duration(seconds: 6));
    expect(rig.positions.watched, watched + 1);
    expect(find.text(l10n.driveLocationOff), findsOneWidget); // no flicker
    rig.move();
    await tester.pumpAndSettle();
    expect(find.text(l10n.driveMoving), findsOneWidget);

    // A refused permission is not asked for again by itself.
    rig.positions.fail(
      const LocationException(LocationFailure.permissionDenied),
    );
    rig.now = rig.now.add(const Duration(seconds: 12));
    await tester.pump(const Duration(seconds: 12));
    expect(rig.positions.watched, watched + 1);
    expect(find.text(l10n.driveLocationDenied), findsOneWidget);
  });

  testWidgets('the daily limit and the quota say so', (tester) async {
    await openRoute(tester, maxPhotos: 1);
    await startDrive(tester);
    rig.ai.answers.add(
      const ClassificationUnavailable(UnavailableReason.quota),
    );
    await capture(tester);
    expect(find.text(l10n.driveAiQuota), findsOneWidget);
    await endDrive(tester);
    expect(find.text(l10n.driveAiQuota), findsOneWidget);
    await tester.tap(find.text(l10n.checkAgain));
    await tester.pumpAndSettle();
    expect(find.text(l10n.detectionCounter(1, 1)), findsOneWidget);
    await tester.tap(find.text(l10n.finishAndReturn));
    await tester.pumpAndSettle();
    await startDrive(tester);
    expect(find.text(l10n.driveDailyLimit(1)), findsOneWidget);
  });

  testWidgets('the findings wait when the worker leaves S-4', (tester) async {
    await openRoute(tester);
    await review(tester, [
      FakeDriveClassifier.finding(),
      FakeDriveClassifier.finding(type: IssueType.waste),
      FakeDriveClassifier.finding(type: IssueType.brokenLight, confidence: 0.6),
    ]);
    expect(find.text(l10n.findingUnsure), findsOneWidget);
    expect(find.text('en: broken_light'), findsOneWidget);
    await tapText(tester, l10n.nextDetection);
    expect(find.text(l10n.detectionCounter(2, 3)), findsOneWidget);
    await tapText(tester, l10n.reject);
    expect(find.text('en: waste'), findsOneWidget);
    await tester.tap(find.text(l10n.undo));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.finishAndReturn));
    await tester.pumpAndSettle();
    expect(find.text(l10n.findingsWaiting(3)), findsOneWidget);
  });

  testWidgets('correcting the type and the severity (FR-18)', (tester) async {
    await openRoute(tester);
    await review(tester, [FakeDriveClassifier.finding()]);
    expect(find.text(l10n.findingCorrected), findsNothing);
    await tapText(tester, l10n.correctFinding);
    expect(find.text(l10n.severityOptional), findsNothing);
    await tester.tap(find.byType(DropdownButtonFormField<IssueType>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.typeWaste).last);
    await tester.pumpAndSettle();
    // Closing the sheet without saving changes nothing.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(rig.box.findings.single.isCorrected, isFalse);

    await tapText(tester, l10n.correctFinding);
    await tester.tap(find.byType(DropdownButtonFormField<IssueType>));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.typeWaste).last);
    await tester.pumpAndSettle();
    await tapText(tester, l10n.saveChanges);
    expect(find.text(l10n.findingCorrected), findsOneWidget);
    expect(find.text(l10n.typeWaste), findsOneWidget);
    await tapText(tester, l10n.approve);
    expect(rig.reports.submitted.single.type, IssueType.waste);
  });

  testWidgets('logging out asks before it deletes photos (FR-87)', (
    tester,
  ) async {
    await openRoute(tester);
    Future<void> logout() async {
      tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
      await tester.pumpAndSettle();
      await tapText(tester, l10n.logout);
      await tester.pumpAndSettle();
    }

    await review(tester, [FakeDriveClassifier.finding()]);
    await goBack(tester);
    await logout();
    expect(find.text(l10n.logoutDeletesMessage(1)), findsOneWidget);
    await tester.tap(find.text(l10n.cancel));
    await tester.pumpAndSettle();
    expect(rig.box.count, 1);
    await tester.tap(find.text(l10n.logout));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.logoutAndDelete));
    await tester.pumpAndSettle();
    expect(find.text(l10n.dailyRouteTitle), findsNothing);
    expect(rig.box.count, 0);
    expect(rig.store.files, isEmpty);
  });

  testWidgets('logging out without photos asks nothing', (tester) async {
    await openRoute(tester);
    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    await tapText(tester, l10n.logout);
    await tester.pumpAndSettle();
    expect(find.text(l10n.logoutDeletesTitle), findsNothing);
    expect(find.text(l10n.dailyRouteTitle), findsNothing);
  });

  testWidgets('a full phone is said on S-4', (tester) async {
    await openRoute(tester);
    rig.store.isFull = true;
    await review(tester, [FakeDriveClassifier.finding()]);
    await tapText(tester, l10n.findingsNotKept);
    expect(find.text(l10n.findingsKept(7)), findsNothing);
  });

  testWidgets('already known, and the message after approving', (tester) async {
    await openRoute(tester);
    rig.issues.put(
      Issue(
        id: 'open',
        type: IssueType.pothole,
        severity: 3,
        status: IssueStatus.received,
        lat: DriveRig.place.latitude + 0.0001, // 11 m
        lng: DriveRig.place.longitude,
        geohash: '',
        priorityScore: 0,
        reportersCount: 1,
        createdAt: DateTime(2026, 12),
        descriptionHe: '',
        descriptionAr: '',
      ),
    );
    await review(tester, [
      FakeDriveClassifier.finding(),
      FakeDriveClassifier.finding(type: IssueType.waste),
    ]);
    expect(find.text(l10n.findingAlreadyKnown), findsOneWidget);
    rig.reports.result = const SubmitResult(SubmitOutcome.joined);
    await tapText(tester, l10n.approve);
    expect(find.text(l10n.findingJoinedIssue), findsOneWidget);
    // Waste at the same place is another problem.
    expect(find.text('en: waste'), findsOneWidget);
    expect(find.text(l10n.findingAlreadyKnown), findsNothing);
    rig.reports.failNextWrite = Exception('refused');
    await tapText(tester, l10n.approve);
    expect(find.text(l10n.findingNotSaved), findsOneWidget);
    expect(find.text('en: waste'), findsOneWidget);
  });

  testWidgets('a rough place is chosen on the map before approving', (
    tester,
  ) async {
    await openRoute(tester);
    await review(tester, [FakeDriveClassifier.finding()], accuracy: 80);
    expect(find.text(l10n.findingNeedsPlace), findsOneWidget);
    await tapText(tester, l10n.approve);
    expect(rig.reports.submitCalls, 0);
    await tapText(tester, l10n.pickLocationTitle);
    expect(find.byType(LocationPickerScreen), findsOneWidget);
    await tester.tap(find.text(l10n.confirmLocation));
    await tester.pumpAndSettle();
    expect(find.text(l10n.findingNeedsPlace), findsNothing);
    await tapText(tester, l10n.approve);
    expect(rig.reports.writes, 1);
  });

  testWidgets('photos without an answer can be deleted, with undo', (
    tester,
  ) async {
    await openRoute(tester);
    await review(tester, const [
      ClassificationUnavailable(UnavailableReason.timeout),
    ]);
    expect(find.text(l10n.driveNoAnswer(1)), findsOneWidget);
    await tester.tap(find.text(l10n.deleteWaitingPhotos));
    await tester.pumpAndSettle();
    expect(rig.box.waitingCount, 0);
    expect(find.text(l10n.noFindingsText), findsOneWidget);
    await tester.tap(find.text(l10n.undo));
    await tester.pumpAndSettle();
    expect(rig.box.waitingCount, 1);
  });

  testWidgets('signing out during a drive closes it and deletes the '
      'findings', (tester) async {
    await openRoute(tester);
    await startDrive(tester);
    await capture(tester);
    expect(rig.box.findings, hasLength(1));
    final app = tester.widget<CityLensApp>(find.byType(CityLensApp));
    await app.authRepository.signOut();
    await tester.pumpAndSettle();
    expect(find.byType(DriveModeScreen), findsNothing);
    expect(rig.camera.isOpen, isFalse);
    expect(rig.box.findings, isEmpty);
  });
}
