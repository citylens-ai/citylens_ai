// NFR-10, second part of contrast_test.dart: dialogs, menus, sheets,
// messages, notices and the map, in light and in dark mode.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/close_task/after_photo_camera_screen.dart';
import 'package:citylens_ai/features/close_task/navigate_button.dart';
import 'package:citylens_ai/features/close_task/task_details_screen.dart';
import 'package:citylens_ai/features/report/classification.dart';
import 'package:citylens_ai/l10n/app_localizations_he.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/location/location_service.dart';
import 'package:citylens_ai/screens/detections_review_screen.dart';
import 'package:citylens_ai/screens/drive_mode_screen.dart';
import 'package:citylens_ai/theme.dart';
import 'package:citylens_ai/widgets/language_menu_button.dart';
import 'package:citylens_ai/widgets/startup_error_screen.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'after_photo_camera_test.dart' show FakeCameraPlatform;
import 'contrast_test.dart' show contrast, expectReadable, showAlone;
import 'contrast_test.dart' as screens show startApp;
import 'fakes/map_cache.dart';
import 'my_reports_test.dart' show openMyReports;
import 'new_report_test.dart'
    show ReportRig, openNewReport, reveal, sendLabel, tapButton;
import 'ops_room_test.dart' as ops show openOpsRoom, tapText;
import 'task_details_test.dart' show openFirstTask, tapVisible;
import 'widget_test.dart' show logIn, tapText;

final _l10n = AppLocalizationsHe();
final Finder _message = find.byType(SnackBar);

/// The color of [input] on the dark map: what [darkMapFilter] does.
Color _onDarkMap(Color input) {
  // ColorFilter has no getter for its matrix, so read it from its text.
  final m = RegExp(r'-?\d+(\.\d+)?')
      .allMatches('$darkMapFilter')
      .map((match) => double.parse(match[0]!))
      .toList();
  expect(m, hasLength(20));
  double channel(int row) =>
      ((m[row * 5] * input.r * 255 +
                  m[row * 5 + 1] * input.g * 255 +
                  m[row * 5 + 2] * input.b * 255 +
                  m[row * 5 + 4]) /
              255)
          .clamp(0, 1);
  return Color.from(
    alpha: 1,
    red: channel(0),
    green: channel(1),
    blue: channel(2),
  );
}

void main() {
  late Directory dir;
  late ReportRig rig;

  setUpAll(mockMapCache);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setAppLanguage('he');
    dir = Directory.systemTemp.createTempSync('citylens_contrast_report');
    rig = ReportRig(dir);
  });
  tearDown(() {
    appAppearance.value = ThemeMode.system;
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  group('dark map', () {
    // Colors of the OpenStreetMap standard style.
    const land = Color(0xFFF2EFE9);
    const built = Color(0xFFE0DFDF);
    const farm = Color(0xFFEEF0D5);
    const park = Color(0xFFCDEBB0);

    for (final (name, area) in [
      ('land', land),
      ('built area', built),
      ('fields', farm),
      ('park', park),
    ]) {
      test('names are readable on $name', () {
        final background = _onDarkMap(area);
        // Street names are black, place names dark gray.
        for (final text in [const Color(0xFF000000), const Color(0xFF444444)]) {
          expect(
            contrast(_onDarkMap(text), background),
            greaterThanOrEqualTo(4.5),
          );
        }
      });

      test('the route line and the pin stand out on $name', () {
        final background = _onDarkMap(area);
        final scheme = buildDarkTheme().colorScheme;
        expect(contrast(scheme.primary, background), greaterThan(3));
        expect(contrast(scheme.error, background), greaterThan(3));
      });
    }

    test('roads differ from the land, and nothing is pure black', () {
      final ground = _onDarkMap(land);
      final road = _onDarkMap(const Color(0xFFFFFFFF));
      expect(contrast(road, ground), greaterThan(1.2));
      expect(road.computeLuminance(), greaterThan(0.02));
    });
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    group(mode.name, () {
      setUp(() => appAppearance.value = mode);

      testWidgets('S-1: language menu, reset sent', (tester) async {
        await screens.startApp(tester, mode);
        await tester.tap(find.byType(LanguageMenuButton));
        await tester.pumpAndSettle();
        await expectReadable(
          tester,
          'language menu',
          within: find.byType(MenuItemButton),
        );
        await tester.tap(find.text('עברית').last);
        await tester.pumpAndSettle();

        await tapText(tester, _l10n.forgotPassword);
        await tester.enterText(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(EditableText),
          ),
          'resident@test.com',
        );
        await expectReadable(
          tester,
          'reset dialog, filled',
          within: find.byType(AlertDialog),
        );
        await tapText(tester, _l10n.sendResetLink);
        await expectReadable(tester, 'reset sent', within: _message);
      });

      testWidgets('S-6: suggestion, sent', (tester) async {
        await openNewReport(tester, rig);
        await tapButton(tester, _l10n.takePhoto);
        await expectReadable(tester, 'S-6 with a suggestion');
        await reveal(tester, find.text(_l10n.locationDetected));
        await expectReadable(tester, 'S-6 location');
        await tapButton(tester, sendLabel);
        await expectReadable(tester, 'S-6 sent');
      });

      testWidgets('S-6: AI unavailable, no location permission', (
        tester,
      ) async {
        rig.classifier.outcome = const ClassificationUnavailable(
          UnavailableReason.timeout,
        );
        rig.location.failure = LocationFailure.permissionDeniedForever;
        await openNewReport(tester, rig);
        await tapButton(tester, _l10n.takePhoto);
        await expectReadable(tester, 'S-6 AI unavailable');
        await reveal(tester, find.text(_l10n.locationDeniedForever));
        await expectReadable(tester, 'S-6 location blocked');
      });

      testWidgets('S-6: no issue found', (tester) async {
        rig.classifier.outcome = const NoIssueFound();
        await openNewReport(tester, rig);
        await tapButton(tester, _l10n.takePhoto);
        // Half a label at the edge of the list cannot be measured: show them all.
        await Scrollable.ensureVisible(
          tester.element(find.byType(ChoiceChip).last),
          alignment: 1,
        );
        await tester.pumpAndSettle();
        expect(find.byType(ChoiceChip).hitTestable(), findsNWidgets(5));
        await expectReadable(tester, 'S-6 no issue');
      });

      testWidgets('S-7 with a report', (tester) async {
        await openNewReport(tester, rig);
        await tapButton(tester, _l10n.takePhoto);
        await tapButton(tester, sendLabel);
        await tapButton(tester, 'הדיווחים שלי');
        await expectReadable(tester, 'S-7 list');
      });

      testWidgets('S-7 without reports', (tester) async {
        await openMyReports(tester, rig);
        await expectReadable(tester, 'S-7 empty');
      });

      testWidgets('S-5: close failed, then waiting to be sent', (tester) async {
        final issues = await openFirstTask(
          tester,
          takePhoto: () => Uint8List.fromList([1]),
        );
        issues.closeError = StateError('permission-denied');
        await tapVisible(tester, _l10n.takeAfterPhoto);
        await tester.tap(find.text(_l10n.closeTask));
        await tester.pumpAndSettle();
        expect(find.text(_l10n.closeFailed), findsOneWidget);
        await expectReadable(tester, 'close failed', within: _message);

        issues.closeError = null;
        final server = Completer<void>();
        issues.closeWaitsFor = server.future;
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
        await tester.tap(find.text(_l10n.closeTask));
        await tester.pump(const Duration(seconds: 6));
        await tester.pumpAndSettle();
        await expectReadable(tester, 'close is waiting', within: _message);
        server.complete();
        await tester.pumpAndSettle();
      });

      testWidgets('S-5: no navigation app, message with an action', (
        tester,
      ) async {
        await showAlone(
          tester,
          mode,
          Scaffold(
            body: Center(
              child: NavigateButton(
                lat: 32.71,
                lng: 35.56,
                open: (_, _) async => false,
              ),
            ),
          ),
        );
        await tapText(tester, _l10n.navigateToTask);
        await expectReadable(tester, 'navigation message');
      });

      testWidgets('S-8: urgent message, no match', (tester) async {
        await ops.openOpsRoom(tester);
        await ops.tapText(tester, 'פנס שבור');
        await ops.tapText(tester, _l10n.markUrgentAction);
        await expectReadable(tester, 'marked urgent', within: _message);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();

        await tester.pumpWidget(const SizedBox()); // a new start of the app
        await ops.openOpsRoom(tester, issues: const []);
        await expectReadable(tester, 'S-8 empty');
        await tester.tap(find.text(_l10n.tabStatus));
        await tester.pumpAndSettle();
        await expectReadable(tester, 'S-8 empty sections');

        await tester.pumpWidget(const SizedBox());
        await ops.openOpsRoom(tester, loadError: StateError('denied'));
        await expectReadable(tester, 'S-8 load error');
      });

      testWidgets('S-8: a changed filter, then no match', (tester) async {
        await ops.openOpsRoom(tester);
        await ops.tapText(tester, 'סוג: הכול');
        await ops.tapText(tester, 'פנס שבור'); // severity 2
        await expectReadable(tester, 'S-8 changed filter');
        await ops.tapText(tester, 'חומרה: הכול');
        await ops.tapText(tester, '4 ומעלה');
        await expectReadable(tester, 'S-8 no match');
      });

      testWidgets('S-5: the task is gone', (tester) async {
        await showAlone(tester, mode, const TaskDetailsScreen());
        await expectReadable(tester, 'S-5 not found');
      });

      testWidgets('after camera without permission', (tester) async {
        final realPlatform = CameraPlatform.instance;
        final camera = FakeCameraPlatform();
        CameraPlatform.instance = camera;
        addTearDown(() => CameraPlatform.instance = realPlatform);
        camera.permission.future.ignore(); // until the screen asks
        camera.permission.completeError(
          CameraException('CameraAccessDenied', null),
        );
        await showAlone(tester, mode, const AfterPhotoCameraScreen());
        expect(find.text(_l10n.cameraPermissionDenied), findsOneWidget);
        // Nothing to press without a camera.
        expect(find.byType(FloatingActionButton), findsNothing);
        await expectReadable(tester, 'camera without permission');
      });

      testWidgets('startup error', (tester) async {
        tester.platformDispatcher.platformBrightnessTestValue =
            mode == ThemeMode.dark ? Brightness.dark : Brightness.light;
        addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
        await tester.pumpWidget(const StartupErrorScreen(message: 'TEST'));
        await expectReadable(tester, 'startup error');
      });

      testWidgets('S-2: empty route, map did not load', (tester) async {
        await screens.startApp(tester, mode);
        await logIn(tester, 'crew@test.com');
        // Report a failed tile, as flutter_map does without a network.
        final tiles = tester.widget<TileLayer>(find.byType(TileLayer));
        final tile = TileImage(
          vsync: const TestVSync(),
          coordinates: const TileCoordinates(0, 0, 0),
          imageProvider: MemoryImage(Uint8List(0)),
          onLoadComplete: (_) {},
          onLoadError: (_, _, _) {},
          tileDisplay: const TileDisplay.instantaneous(),
          errorImage: null,
          cancelLoading: Completer<void>(),
        );
        addTearDown(tile.dispose);
        tiles.errorTileCallback!(tile, 'no network', null);
        tester.binding.scheduleFrame();
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.text(_l10n.mapLoadFailed), findsOneWidget);
        await expectReadable(tester, 'map did not load');
      });

      testWidgets('S-3: end drive dialog; S-4: message with Undo', (
        tester,
      ) async {
        await showAlone(tester, mode, const DriveModeScreen());
        await tapText(tester, _l10n.captureNow);
        await expectReadable(tester, 'photo captured', within: _message);
        await tester.pump(const Duration(seconds: 5)); // it covers the button
        await tester.pumpAndSettle();
        await tapText(tester, _l10n.endDrive);
        await expectReadable(
          tester,
          'end drive',
          within: find.byType(AlertDialog),
        );

        await tester.pumpWidget(const SizedBox());
        await showAlone(tester, mode, const DetectionsReviewScreen());
        await tapText(tester, _l10n.reject);
        await expectReadable(tester, 'rejected', within: _message);
      });
    });
  }
}
