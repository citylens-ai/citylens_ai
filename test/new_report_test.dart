// Tests for S-6 New report wired to the real flow (SF-2: FR-4, FR-5, FR-6,
// US-1): photo -> blur -> AI + location -> send. Everything outside the app
// is a fake: camera, photo processor, AI, location and Firestore.

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';

import 'package:citylens_ai/features/report/classification.dart';
import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/location/location_service.dart';
import 'package:citylens_ai/location/village.dart';
import 'package:citylens_ai/media/photo_processor.dart';
import 'package:citylens_ai/features/report/report_photo.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/features/report/new_report_controller.dart';
import 'package:citylens_ai/features/report/report_repository.dart';
import 'package:citylens_ai/features/report/severity_picker.dart';
import 'package:citylens_ai/widgets/severity_label.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_report_repository.dart';
import 'fakes/fake_classification_service.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';
import 'widget_test.dart' show chooseLanguage, logIn;

/// All the fakes S-6 uses, plus a fake camera.
class ReportRig {
  ReportRig(this.dir);

  final Directory dir;
  final reports = FakeReportRepository();

  /// A real (tiny) JPEG, so Image.memory on S-6 can show it.
  final processor = FakePhotoProcessor(
    result: img.encodeJpg(img.Image(width: 8, height: 8)),
  );
  final classifier = FakeClassificationService();
  final location = FakeLocationService();

  /// When set, the camera throws this.
  Object? cameraError;

  /// When true, the resident closes the camera without a photo.
  bool cancelCamera = false;

  /// When set, the camera "stays open" (or the permission dialog is still
  /// shown) until this completes.
  Completer<void>? holdCamera;

  /// How many times the app asked for the camera.
  int cameraLaunches = 0;
  int photosTaken = 0;

  /// The fake camera: writes a small "original" file, like the real one.
  Future<String?> takePhoto() async {
    cameraLaunches++;
    await holdCamera?.future;
    final error = cameraError;
    if (error != null) throw error;
    if (cancelCamera) return null;
    final file = File('${dir.path}/original_${++photosTaken}.jpg')
      ..writeAsBytesSync(const [1, 2, 3]);
    return file.path;
  }

  /// The photo the resident picks from the gallery. Null: closed.
  PickedPhoto? galleryPhoto;
  Object? galleryError;

  /// The dates that "is it still there?" was asked about, and the answer
  /// (only when a test uses the controller without a screen).
  final List<DateTime?> askedDates = [];
  bool stillThere = true;

  Future<PickedPhoto?> pickPhoto() async {
    if (galleryError case final error?) throw error;
    return galleryPhoto;
  }

  /// A file like the copy that the picker makes.
  PickedPhoto newGalleryPhoto({DateTime? takenAt, LatLng? point}) {
    final file = File('${dir.path}/gallery_${++photosTaken}.jpg')
      ..writeAsBytesSync(const [1, 2, 3]);
    return galleryPhoto = PickedPhoto(
      file.path,
      takenAt: takenAt,
      point: point,
    );
  }

  NewReportController controller() => NewReportController(
    takePhotoFile: takePhoto,
    pickPhotoFile: pickPhoto,
    isStillThere: (takenAt) async {
      askedDates.add(takenAt);
      return stillThere;
    },
    processor: processor,
    classifier: classifier,
    location: location,
    reports: reports,
    userId: 'resident@test.com',
    languageCode: () => 'he',
  );
}

const sendLabel = 'שלח דיווח';

/// Starts the app and logs in as a resident: S-6 is the home screen.
Future<void> openNewReport(
  WidgetTester tester,
  ReportRig rig, {
  double textScale = 1.0,
  String? language,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    CityLensApp(
      authRepository: FakeAuthRepository(),
      issueRepository: rig.reports.issues,
      photoProcessor: rig.processor,
      locationService: rig.location,
      classificationService: rig.classifier,
      reportRepository: rig.reports,
      takeReportPhoto: rig.takePhoto,
      pickReportPhoto: rig.pickPhoto,
    ),
  );
  await tester.pumpAndSettle();
  var loginLabel = 'כניסה';
  if (language == 'ar') {
    await chooseLanguage(tester, 'العربية');
    loginLabel = 'دخول';
  } else if (language == 'en') {
    await chooseLanguage(tester, 'English');
    loginLabel = 'Log in';
  }
  await logIn(tester, 'resident@test.com', loginLabel: loginLabel);
}

/// Scrolls S-6 until [finder] is built and on screen. ListView builds only
/// what is near the screen, so a card further down is not found before.
Future<Finder> reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
  return finder;
}

/// The button (any Material button type) that shows [label].
Finder button(String label) => find.ancestor(
  of: find.text(label),
  matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
);

bool isEnabled(WidgetTester tester, String label) =>
    tester.widget<ButtonStyleButton>(button(label).first).enabled;

Future<void> tapButton(WidgetTester tester, String label) async {
  await reveal(tester, button(label));
  await tester.tap(button(label).first);
  await tester.pumpAndSettle();
}

/// Taps the type chip that shows [label].
Future<void> chooseType(WidgetTester tester, String label) async {
  final chip = await reveal(tester, find.widgetWithText(ChoiceChip, label));
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

void main() {
  late Directory dir;
  late ReportRig rig;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setAppLanguage('he');
    dir = Directory.systemTemp.createTempSync('citylens_report_test');
    rig = ReportRig(dir);
  });

  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  group('S-6 screen', () {
    testWidgets('happy path: photo, AI suggestion, location, send', (
      tester,
    ) async {
      await openNewReport(tester, rig);
      expect(isEnabled(tester, sendLabel), isFalse); // no photo yet

      await tapButton(tester, 'צלם תמונה');

      // The blurred photo went to the AI, never the original file.
      expect(rig.processor.processedPaths, hasLength(1));
      expect(File(rig.processor.processedPaths.single).existsSync(), isFalse);
      expect(rig.classifier.photos.single, rig.processor.result);

      // Confident answer: type, severity and description are filled in.
      expect(find.text('הצעת AI'), findsOneWidget);
      final chip = tester.widget<ChoiceChip>(
        find.widgetWithText(ChoiceChip, 'פנס שבור'),
      );
      expect(chip.selected, isTrue);
      expect(find.text('חומרה 4'), findsOneWidget);
      expect(find.text('פנס רחוב שבור ליד צומת'), findsOneWidget);
      expect(await reveal(tester, find.text('המיקום זוהה')), findsOneWidget);
      expect(isEnabled(tester, sendLabel), isTrue);

      await tapButton(tester, sendLabel);
      expect(find.text('הדיווח נשלח. תודה!'), findsOneWidget);

      expect(rig.reports.writes, 1);
      final issue = rig.reports.issues.issues.values.single;
      expect(issue.type, IssueType.brokenLight);
      expect(issue.severity, 4);
      expect(issue.status, IssueStatus.received);
      expect(issue.classificationPending, isFalse);
      expect(issue.descriptionHe, 'פנס רחוב שבור ליד צומת');
      expect(issue.lat, 32.7101);
      final report = rig.reports.reports.values.single;
      expect(report.userId, 'resident@test.com');
      expect(report.description, 'פנס רחוב שבור ליד צומת');
      expect(rig.reports.photos.values.single.jpeg, rig.processor.result);

      // "New report" starts an empty draft.
      await tapButton(tester, 'דיווח חדש');
      expect(find.text('צלם תמונה'), findsOneWidget);
      expect(isEnabled(tester, sendLabel), isFalse);
    });

    testWidgets('changing light / dark keeps a half filled report (US-33)', (
      tester,
    ) async {
      addTearDown(() => appAppearance.value = ThemeMode.system);
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      await chooseType(tester, 'בור בכביש');
      final field = await reveal(tester, find.byType(TextField));
      await tester.enterText(field, 'חצי תיאור');

      for (final mode in [ThemeMode.dark, ThemeMode.light]) {
        appAppearance.value = mode;
        await tester.pumpAndSettle();
        expect(find.text('חצי תיאור'), findsOneWidget);
        final chip = await reveal(
          tester,
          find.widgetWithText(ChoiceChip, 'בור בכביש'),
        );
        expect(tester.widget<ChoiceChip>(chip).selected, isTrue);
      }
      expect(rig.photosTaken, 1); // the photo is still there
      expect(isEnabled(tester, sendLabel), isTrue);
    });

    testWidgets('double tap on Send saves one report', (tester) async {
      rig.reports.holdWrites = Completer<void>();
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');

      await tester.tap(button(sendLabel));
      await tester.pump();
      expect(find.text('שולח…'), findsOneWidget);
      await tester.tap(button('שולח…'), warnIfMissed: false);
      await tester.pump();

      rig.reports.holdWrites!.complete();
      await tester.pumpAndSettle();
      expect(rig.reports.submitCalls, 1);
      expect(rig.reports.writes, 1);
      expect(find.text('הדיווח נשלח. תודה!'), findsOneWidget);
    });

    testWidgets('AI unavailable: manual type, saved as pending, severity 3', (
      tester,
    ) async {
      rig.classifier.outcome = const ClassificationUnavailable(
        UnavailableReason.timeout,
      );
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');

      expect(find.textContaining('הסיווג האוטומטי אינו זמין'), findsOneWidget);
      expect(find.text('בחרו סוג תקלה'), findsOneWidget);
      expect(find.byType(SeverityPicker), findsOneWidget);
      expect(find.byType(SeverityLabel), findsNothing);
      expect(isEnabled(tester, sendLabel), isFalse); // no type yet

      await chooseType(tester, 'בור בכביש');
      expect(isEnabled(tester, sendLabel), isTrue);
      await tapButton(tester, sendLabel);

      final issue = rig.reports.issues.issues.values.single;
      expect(issue.type, IssueType.pothole);
      expect(issue.classificationPending, isTrue);
      expect(issue.severity, NewReportController.defaultSeverity);
      expect(issue.descriptionHe, '');
      expect(issue.descriptionAr, '');
    });

    for (final (name, outcome) in <(String, ClassificationOutcome)>[
      ('unavailable', const ClassificationUnavailable(UnavailableReason.error)),
      ('no issue found', const NoIssueFound()),
      ('invalid answers', const NoIssueFound(invalidAnswer: true)),
    ]) {
      testWidgets('$name: the resident may choose the severity', (
        tester,
      ) async {
        rig.classifier.outcome = outcome;
        await openNewReport(tester, rig);
        await tapButton(tester, 'צלם תמונה');
        await chooseType(tester, 'בור בכביש');
        await reveal(tester, find.byType(SeverityPicker));
        int shown() =>
            tester.widget<SeverityPicker>(find.byType(SeverityPicker)).severity;
        expect(shown(), 3); // what is sent without a choice
        await tester.tap(find.text('5'));
        await tester.pumpAndSettle();
        expect(shown(), 5);
        await tapButton(tester, sendLabel);
        if (name == 'no issue found') await tapButton(tester, 'שליחה בכל זאת');

        final issue = rig.reports.issues.issues.values.single;
        expect(issue.severity, 5);
        expect(issue.priorityScore, 52); // the same formula: 10 * 5 + 2
        // The AI still did not classify it.
        expect(issue.classificationPending, isTrue);
      });
    }

    testWidgets('low confidence: the AI severity stays, no buttons', (
      tester,
    ) async {
      rig.classifier.outcome = const ClassificationSuggestion(
        type: IssueType.pothole,
        severity: 2,
        confidence: 0.3,
        descriptionHe: 'א',
        descriptionAr: 'ب',
      );
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      expect(await reveal(tester, find.text('חומרה 2')), findsOneWidget);
      expect(find.byType(SeverityPicker), findsNothing);
    });

    testWidgets('a screen reader hears the severity, its meaning and which '
        'one is chosen', (tester) async {
      final semantics = tester.ensureSemantics();
      rig.classifier.outcome = const NoIssueFound();
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      await reveal(tester, find.byType(SeverityPicker));
      expect(
        tester.getSemantics(find.bySemanticsLabel('חומרה 3')),
        isSemantics(
          isButton: true,
          isChecked: true,
          isInMutuallyExclusiveGroup: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(find.bySemanticsLabel('חומרה 5, 5 = סכנה מיידית')),
        isSemantics(isButton: true, isChecked: false, hasTapAction: true),
      );
      semantics.dispose();
    });

    testWidgets('no AI answer within the time limit: manual choice', (
      tester,
    ) async {
      rig.classifier.hold = Completer<void>();
      await openNewReport(tester, rig);
      await tester.tap(button('צלם תמונה'));
      await tester.pump();
      await tester.pump();
      expect(find.text('ה-AI מזהה את התקלה…'), findsOneWidget);
      expect(isEnabled(tester, sendLabel), isFalse);

      await tester.pump(const Duration(seconds: 13));
      expect(find.textContaining('הסיווג האוטומטי אינו זמין'), findsOneWidget);
      rig.classifier.hold!.complete(); // the late answer is ignored
      await tester.pumpAndSettle();
      expect(find.textContaining('הסיווג האוטומטי אינו זמין'), findsOneWidget);
    });

    testWidgets('unsure AI: "?" message, the suggested type is chosen', (
      tester,
    ) async {
      rig.classifier.outcome = const ClassificationSuggestion(
        type: IssueType.waste,
        severity: 2,
        confidence: 0.6,
        descriptionHe: 'פסולת ליד הפח',
        descriptionAr: 'ar',
      );
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      expect(find.text('ה-AI לא בטוח (?). בדקו את הסוג.'), findsOneWidget);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'פסולת'))
            .selected,
        isTrue,
      );
      expect(isEnabled(tester, sendLabel), isTrue);
    });

    testWidgets('low confidence: no type until the resident chooses', (
      tester,
    ) async {
      rig.classifier.outcome = const ClassificationSuggestion(
        type: IssueType.waste,
        severity: 4,
        confidence: 0.3,
        descriptionHe: 'פסולת',
        descriptionAr: 'ar',
      );
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      expect(find.text('ה-AI לא זיהה בביטחון. בחרו סוג.'), findsOneWidget);
      expect(find.text('הצעת AI'), findsNothing);
      expect(isEnabled(tester, sendLabel), isFalse);

      // Below 0.5 the AI's text is not filled in, so "other" needs one.
      await chooseType(tester, 'אחר');
      expect(isEnabled(tester, sendLabel), isFalse);
      await tester.enterText(
        await reveal(tester, find.byType(TextField)),
        'ספסל שבור',
      );
      await tester.pumpAndSettle();
      await tapButton(tester, sendLabel);
      final issue = rig.reports.issues.issues.values.single;
      expect(issue.type, IssueType.other);
      expect(issue.severity, 4); // the AI did classify
      expect(issue.classificationPending, isFalse);
    });

    group('"other" needs a description', () {
      const message = 'לסוג "אחר" צריך לכתוב תיאור קצר של התקלה.';

      Future<void> type(WidgetTester tester, String text) async {
        await tester.enterText(
          await reveal(tester, find.byType(TextField)),
          text,
        );
        await tester.pumpAndSettle();
      }

      testWidgets('empty, spaces, text', (tester) async {
        rig.classifier.outcome = const NoIssueFound();
        await openNewReport(tester, rig);
        await tapButton(tester, 'צלם תמונה');
        expect(find.text(message), findsNothing); // no type yet
        await chooseType(tester, 'אחר');
        await reveal(tester, find.byType(TextField));
        expect(find.text(message), findsOneWidget);
        expect(isEnabled(tester, sendLabel), isFalse);

        await type(tester, '   \n ');
        expect(find.text(message), findsOneWidget);
        expect(isEnabled(tester, sendLabel), isFalse);

        await type(tester, ' ספסל שבור ');
        expect(find.text(message), findsNothing);
        expect(isEnabled(tester, sendLabel), isTrue);
        await type(tester, '');
        expect(isEnabled(tester, sendLabel), isFalse);

        await type(tester, ' ספסל שבור ');
        await tapButton(tester, sendLabel);
        await tapButton(tester, 'שליחה בכל זאת'); // FR-74
        final report = rig.reports.reports.values.single;
        expect(report.type, IssueType.other);
        expect(report.description, 'ספסל שבור');
      });

      testWidgets('another type and back', (tester) async {
        rig.classifier.outcome = const NoIssueFound();
        await openNewReport(tester, rig);
        await tapButton(tester, 'צלם תמונה');
        await chooseType(tester, 'אחר');
        expect(isEnabled(tester, sendLabel), isFalse);
        await chooseType(tester, 'פסולת');
        await reveal(tester, find.byType(TextField));
        expect(find.text(message), findsNothing);
        expect(isEnabled(tester, sendLabel), isTrue);
        await chooseType(tester, 'אחר');
        await reveal(tester, find.byType(TextField));
        expect(find.text(message), findsOneWidget);
        expect(isEnabled(tester, sendLabel), isFalse);
        // Every other type is sent without a description, as before.
        await chooseType(tester, 'פסולת');
        await tapButton(tester, sendLabel);
        await tapButton(tester, 'שליחה בכל זאת'); // FR-74
        expect(rig.reports.reports.values.single.description, '');
      });

      for (final (text, ready) in [('ספסל שבור', true), ('', false)]) {
        testWidgets('suggested by the AI with "$text"', (tester) async {
          rig.classifier.outcome = ClassificationSuggestion(
            type: IssueType.other,
            severity: 2,
            confidence: 0.9,
            descriptionHe: text,
            descriptionAr: text,
          );
          await openNewReport(tester, rig);
          await tapButton(tester, 'צלם תמונה');
          await reveal(tester, find.byType(TextField));
          expect(find.text(message), ready ? findsNothing : findsOneWidget);
          expect(isEnabled(tester, sendLabel), ready);
        });
      }
    });

    testWidgets('no issue found: retake or choose by hand', (tester) async {
      rig.classifier.outcome = const NoIssueFound();
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      expect(find.textContaining('לא זוהתה תקלה בתמונה'), findsOneWidget);

      // Retake: a new photo goes to the AI again.
      rig.classifier.outcome = FakeClassificationService.confidentBrokenLight;
      await tapButton(tester, 'צלם שוב');
      expect(rig.classifier.photos, hasLength(2));
      expect(find.text('הצעת AI'), findsOneWidget);
    });

    testWidgets('location denied: Send opens only after a map point', (
      tester,
    ) async {
      rig.location.failure = LocationFailure.permissionDenied;
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');

      expect(
        await reveal(
          tester,
          find.text('אין הרשאת מיקום. סמנו את המיקום על המפה.'),
        ),
        findsOneWidget,
      );
      expect(isEnabled(tester, sendLabel), isFalse); // type, but no location

      await tapButton(tester, 'בחירה על המפה');
      expect(find.text('בחירת מיקום'), findsOneWidget);
      await tester.tap(find.text('אישור המיקום'));
      await tester.pumpAndSettle();

      expect(
        await reveal(tester, find.text('המיקום נבחר על המפה')),
        findsOneWidget,
      );
      expect(isEnabled(tester, sendLabel), isTrue);
      await tapButton(tester, sendLabel);
      final issue = rig.reports.issues.issues.values.single;
      expect(issue.lat, villageCenter.latitude);
      expect(issue.lng, villageCenter.longitude);
    });

    testWidgets('location blocked: a button opens the app settings', (
      tester,
    ) async {
      rig.location.failure = LocationFailure.permissionDeniedForever;
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      await tapButton(tester, 'פתח הגדרות');
      expect(rig.location.appSettingsOpened, 1);

      // Back from the settings with the permission given: try again.
      rig.location.failure = null;
      await tapButton(tester, 'נסה שוב');
      expect(await reveal(tester, find.text('המיקום זוהה')), findsOneWidget);
      expect(isEnabled(tester, sendLabel), isTrue);
    });

    testWidgets('low accuracy shows a hint to check the map', (tester) async {
      rig.location.location = const DeviceLocation(
        villageCenter,
        accuracyMeters: 120,
      );
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      expect(await reveal(tester, find.textContaining('±120')), findsOneWidget);
    });

    testWidgets('offline: "saved, will be sent" after 10 seconds', (
      tester,
    ) async {
      rig.reports.holdWrites = Completer<void>();
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      await tester.tap(button(sendLabel));
      await tester.pump();

      await tester.pump(const Duration(seconds: 11));
      expect(
        find.text('הדיווח נשמר במכשיר, ויישלח כשהחיבור יחזור.'),
        findsOneWidget,
      );

      // The connection returns: the queued write completes.
      rig.reports.holdWrites!.complete();
      await tester.pumpAndSettle();
      expect(rig.reports.writes, 1);
    });

    testWidgets('a failed send can be retried, still one report', (
      tester,
    ) async {
      rig.reports.failNextWrite = Exception('permission-denied');
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      await tapButton(tester, sendLabel);
      expect(find.text('השליחה נכשלה. נסו שוב.'), findsOneWidget);
      expect(isEnabled(tester, sendLabel), isTrue);

      await tapButton(tester, sendLabel);
      expect(rig.reports.writes, 1);
      expect(rig.reports.reports.keys, ['report1']); // the same ids
    });

    testWidgets('camera denied shows a message and a settings button', (
      tester,
    ) async {
      rig.cameraError = const CameraAccessDeniedException();
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      expect(find.textContaining('אין הרשאה למצלמה'), findsOneWidget);
      await tapButton(tester, 'פתח הגדרות');
      expect(rig.location.appSettingsOpened, 1);
    });

    testWidgets('two taps while the camera opens launch it once', (
      tester,
    ) async {
      rig.holdCamera = Completer<void>();
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      // The permission dialog closes: the app is paused and resumed.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(rig.cameraLaunches, 1);
      await tapButton(tester, 'צלם תמונה'); // ignored: still opening
      expect(rig.cameraLaunches, 1);

      rig.holdCamera!.complete();
      await tester.pumpAndSettle();
      expect(rig.photosTaken, 1);
      expect(isEnabled(tester, sendLabel), isTrue);
    });

    testWidgets('closing the camera without a photo changes nothing', (
      tester,
    ) async {
      rig.cancelCamera = true;
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      expect(rig.processor.processedPaths, isEmpty);
      expect(find.text('צלם תמונה'), findsOneWidget);
    });

    testWidgets('photo processing failed: take it again', (tester) async {
      rig.processor.failNext = PhotoProcessingFailure.faceDetectionFailed;
      await openNewReport(tester, rig);
      await tapButton(tester, 'צלם תמונה');
      expect(find.text('לא ניתן היה לעבד את התמונה. צלם שוב'), findsOneWidget);
      expect(rig.classifier.photos, isEmpty); // nothing sent to the AI
      expect(find.text('צלם תמונה'), findsOneWidget);
    });

    // The longest texts on S-6: the AI and location messages, the chips and
    // the result card, at 130% text in every language. Any layout overflow
    // fails the test.
    for (final (language, labels) in [
      (
        'he',
        (
          'צלם תמונה',
          'בחירה על המפה',
          'אישור המיקום',
          'בור בכביש',
          'שלח דיווח',
        ),
      ),
      (
        'ar',
        (
          'التقط صورة',
          'اختيار على الخريطة',
          'تأكيد الموقع',
          'حفرة في الشارع',
          'أرسل البلاغ',
        ),
      ),
      (
        'en',
        (
          'Take photo',
          'Choose on map',
          'Confirm location',
          'Pothole',
          'Send report',
        ),
      ),
    ]) {
      testWidgets('fits at 130% text in $language', (tester) async {
        rig.classifier.outcome = const ClassificationUnavailable(
          UnavailableReason.error,
        );
        rig.location.failure = LocationFailure.permissionDeniedForever;
        await openNewReport(tester, rig, textScale: 1.3, language: language);
        final (take, onMap, confirm, pothole, send) = labels;
        await tapButton(tester, take);
        await chooseType(tester, pothole);
        await tapButton(tester, onMap);
        await tester.tap(find.text(confirm));
        await tester.pumpAndSettle();
        await tapButton(tester, send); // then the result card
        expect(rig.reports.writes, 1);
      });
    }
  });

  // SF-9: the report joined an issue that is already known.
  group('S-6 after a merge', () {
    for (final (language, take, send, results) in [
      (
        'he',
        'צלם תמונה',
        sendLabel,
        [
          (
            SubmitOutcome.joined,
            2,
            'התקלה כבר מטופלת',
            'צירפנו את הדיווח שלך לתקלה קיימת. סטטוס: מתוכנן. '
                'דיווחו עליה שני תושבים.',
          ),
          (
            SubmitOutcome.joined,
            14,
            'התקלה כבר מטופלת',
            'צירפנו את הדיווח שלך לתקלה קיימת. סטטוס: מתוכנן. '
                'דיווחו עליה 14 תושבים.',
          ),
          (
            SubmitOutcome.alreadyReported,
            1,
            'כבר דיווחת על התקלה הזו',
            'שמרנו גם את הדיווח החדש. סטטוס: מתוכנן. '
                'דיווח עליה תושב אחד.',
          ),
        ],
      ),
      (
        'ar',
        'التقط صورة',
        'أرسل البلاغ',
        [
          (
            SubmitOutcome.joined,
            2,
            'العطل قيد المعالجة بالفعل',
            'أضفنا بلاغك إلى عطل قائم. الحالة: STATUS. أبلغ عنه ساكنان.',
          ),
          (
            SubmitOutcome.joined,
            3,
            'العطل قيد المعالجة بالفعل',
            'أضفنا بلاغك إلى عطل قائم. الحالة: STATUS. أبلغ عنه 3 سكان.',
          ),
          (
            SubmitOutcome.alreadyReported,
            1,
            'سبق أن أبلغت عن هذا العطل',
            'حفظنا بلاغك الجديد أيضًا. الحالة: STATUS. أبلغ عنه ساكن واحد.',
          ),
        ],
      ),
      (
        'en',
        'Take photo',
        'Send report',
        [
          (
            SubmitOutcome.joined,
            2,
            'This issue is already being handled',
            'We added your report to an existing issue. Status: Planned. '
                '2 residents reported it.',
          ),
          (
            SubmitOutcome.alreadyReported,
            1,
            'You already reported this issue',
            'We saved your new report too. Status: Planned. '
                '1 resident reported it.',
          ),
        ],
      ),
    ]) {
      for (final (outcome, count, title, text) in results) {
        testWidgets('$language, ${outcome.name}, count $count, at 130%', (
          tester,
        ) async {
          rig.reports.result = SubmitResult(
            outcome,
            status: IssueStatus.planned,
            reportersCount: count,
          );
          await openNewReport(tester, rig, textScale: 1.3, language: language);
          await tapButton(tester, take);
          await tapButton(tester, send);
          expect(find.text(title), findsOneWidget);
          final planned = lookupAppLocalizations(Locale(language))
              .statusPlanned;
          expect(
            find.text(text.replaceFirst('STATUS', planned)),
            findsOneWidget,
          );
        });
      }
    }
  });

  group('NewReportController', () {
    test('a new photo after a failed send discards the old draft', () async {
      final controller = rig.controller();
      await controller.takePhoto();
      rig.reports.failNextWrite = StateError('refused');
      await controller.submit();
      expect(controller.error, ReportError.sendFailed);
      expect(rig.reports.discarded, isEmpty, reason: 'may be tried again');

      await controller.takePhoto();
      expect(rig.reports.discarded.single.reportId, 'report1');
      await controller.submit();
      expect(rig.reports.reports.keys, ['report2']);
      controller.dispose();
    });

    test('two quick submits write once', () async {
      final controller = rig.controller();
      addTearDown(controller.dispose);
      await controller.takePhoto();
      expect(controller.canSend, isTrue);

      final first = controller.submit();
      final second = controller.submit(); // ignored: already sending
      await Future.wait([first, second]);
      expect(rig.reports.submitCalls, 1);
      expect(rig.reports.writes, 1);
      expect(controller.step, ReportStep.sent);
    });

    test('the camera can be opened again after it closed or failed', () async {
      final controller = rig.controller();
      addTearDown(controller.dispose);
      rig.cancelCamera = true;
      await controller.takePhoto();
      rig.cameraError = const CameraAccessDeniedException();
      await controller.takePhoto();
      expect(controller.error, ReportError.cameraDenied);

      rig
        ..cancelCamera = false
        ..cameraError = null;
      await controller.takePhoto();
      expect(rig.cameraLaunches, 3);
      expect(controller.photo, isNotNull);
    });

    test('a new photo is a new draft with new ids', () async {
      rig.reports.failNextWrite = Exception('offline');
      final controller = rig.controller();
      addTearDown(controller.dispose);
      await controller.takePhoto();
      await controller.submit();
      expect(controller.error, ReportError.sendFailed);

      await controller.takePhoto(); // retake
      await controller.submit();
      expect(rig.reports.reports.keys, ['report2']);
    });

    test('a map point wins over the device location', () async {
      final controller = rig.controller();
      addTearDown(controller.dispose);
      controller.setPointFromMap(villageCenter);
      await controller.takePhoto();
      expect(controller.point, villageCenter);
      expect(controller.pointFromMap, isTrue);
      expect(rig.location.calls, 0);
    });

    test(
      'an AI answer after the time limit does not replace the choice',
      () async {
        rig.classifier.hold = Completer<void>();
        final controller = NewReportController(
          pickPhotoFile: () async => null,
          isStillThere: (_) async => true,
          takePhotoFile: rig.takePhoto,
          processor: rig.processor,
          classifier: rig.classifier, // it would answer severity 4
          location: rig.location,
          reports: rig.reports,
          userId: 'resident@test.com',
          languageCode: () => 'he',
          classifyTimeout: const Duration(milliseconds: 20),
        );
        addTearDown(controller.dispose);
        final taking = controller.takePhoto();
        await Future<void>.delayed(Duration.zero);
        controller.setSeverity(1); // the AI still works: not yet
        expect(controller.severity, 3);
        await taking;
        expect(controller.outcome, isA<ClassificationUnavailable>());
        controller.setSeverity(1);

        rig.classifier.hold!.complete();
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(controller.severity, 1);
        expect(controller.classificationPending, isTrue);
      },
    );

    test('the severity: not over an AI answer, 1 to 5, and a new photo '
        'starts again', () async {
      final controller = rig.controller();
      addTearDown(controller.dispose);
      await controller.takePhoto();
      controller.setSeverity(1);
      expect(controller.severity, 4);

      rig.classifier.outcome = const NoIssueFound();
      await controller.takePhoto();
      for (final wrong in [0, 6]) {
        controller.setSeverity(wrong);
        expect(controller.severity, 3);
      }
      controller.setSeverity(5);
      expect(controller.severity, 5);
      await controller.takePhoto();
      expect(controller.severity, 3);

      // Retake, and now the AI answers: its severity wins.
      controller.setSeverity(5);
      rig.classifier.outcome = FakeClassificationService.confidentBrokenLight;
      await controller.takePhoto();
      expect(controller.severity, 4);
    });

    test('the type cannot change while the AI works', () async {
      rig.classifier.hold = Completer<void>();
      final controller = rig.controller();
      addTearDown(controller.dispose);
      final taking = controller.takePhoto();
      await Future<void>.delayed(Duration.zero);
      expect(controller.classifying, isTrue);
      controller.setType(IssueType.pothole);
      expect(controller.type, isNull);
      rig.classifier.hold!.complete();
      await taking;
      expect(controller.type, IssueType.brokenLight);
    });
  });
}
