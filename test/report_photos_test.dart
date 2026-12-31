// Up to three photos in one report, from the camera or the gallery (SF-2,
// FR-73), "the AI found no issue" (FR-74), reports by the staff (FR-75) and
// all photos for the staff (FR-76).

import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/data/app_services.dart';
import 'package:citylens_ai/features/priority/priority_context.dart';
import 'package:citylens_ai/theme.dart';
import 'package:citylens_ai/features/auth/user_role.dart';
import 'package:citylens_ai/features/auth/chosen_role.dart';
import 'package:citylens_ai/features/close_task/issue_photos.dart';
import 'package:citylens_ai/features/close_task/resident_texts.dart';
import 'package:citylens_ai/features/report/classification.dart';
import 'package:citylens_ai/features/report/new_report_controller.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/media/image_ops.dart';
import 'package:citylens_ai/media/leftover_photos.dart';
import 'package:citylens_ai/media/photo_metadata.dart';
import 'package:citylens_ai/media/photo_processor.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/models/photo.dart';
import 'package:citylens_ai/widgets/app_drawer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fakes/map_cache.dart';
import 'new_report_test.dart' show ReportRig, openNewReport, reveal, sendLabel;
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show logIn;

const _place = LatLng(32.7101, 35.5701);

/// A real JPEG of one color, so that photos can be told apart.
Uint8List _jpeg(int color) => img.encodeJpg(
  img.fill(img.Image(width: 8, height: 8), color: img.ColorRgb8(color, 0, 0)),
);

final _l10n = lookupAppLocalizations(const Locale('he'));

Future<void> _tapText(WidgetTester tester, String text) async {
  await reveal(tester, find.text(text));
  await tester.tap(find.text(text).first);
  await tester.pumpAndSettle();
}

/// One widget with the data services of the app, without the app around it.
class _Alone extends StatelessWidget {
  const _Alone({required this.repo, required this.rig, required this.child});

  final FakeIssueRepository repo;
  final ReportRig rig;
  final Widget child;

  @override
  Widget build(BuildContext context) => AppServices(
    issues: repo,
    photoProcessor: rig.processor,
    takeAfterPhoto: (_, {original}) async => null,
    location: rig.location,
    classifier: rig.classifier,
    reports: rig.reports,
    takeReportPhoto: rig.takePhoto,
    pickReportPhoto: rig.pickPhoto,
    priority: PriorityContext(),
    child: MaterialApp(
      theme: buildLightTheme(),
      locale: appLocale.value,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  setUpAll(mockMapCache);
  setUpAll(loadPhoneFonts);
  late Directory dir;
  late ReportRig rig;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('citylens_photos');
    rig = ReportRig(dir);
  });
  tearDown(() {
    setAppLanguage('he');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  DateTime daysAgo(int days) => DateTime.now().subtract(Duration(days: days));

  /// A controller with [count] photos from the camera, all different.
  Future<NewReportController> withPhotos(int count) async {
    final c = rig.controller();
    addTearDown(c.dispose);
    for (var i = 0; i < count; i++) {
      rig.processor.result = _jpeg(i * 50);
      await (i == 0 ? c.takePhoto() : c.addPhotoFromCamera());
    }
    return c;
  }

  group('photos of a draft', () {
    test('three at most, and only the first one goes to the AI', () async {
      final c = await withPhotos(3);
      expect(c.photos, hasLength(3));
      expect(rig.classifier.photos, [_jpeg(0)]);
      expect(c.canAddPhoto, isFalse);
      await c.addPhotoFromCamera();
      expect(rig.cameraLaunches, 3);
      expect(c.photos, hasLength(3));
    });

    test('another main photo runs the AI again', () async {
      final c = await withPhotos(3);
      await c.makeMain(2);
      expect(c.photo, _jpeg(100));
      expect(
        [for (final photo in c.photos) photo.jpeg],
        [_jpeg(100), _jpeg(0), _jpeg(50)],
      );
      expect(rig.classifier.photos, [_jpeg(0), _jpeg(100)]);
    });

    test('a text the resident wrote survives a new main photo, the AI text '
        'does not', () async {
      final c = await withPhotos(2);
      final aiText = c.description.text;
      expect(aiText, isNotEmpty);
      await c.makeMain(1);
      expect(c.description.text, aiText); // filled in again
      c.description.text = 'my own words';
      await c.makeMain(1);
      expect(c.description.text, 'my own words');
    });

    test('an AI answer about the old main photo is ignored', () async {
      final c = await withPhotos(2);
      rig.classifier.outcome = const NoIssueFound();
      await c.makeMain(1);
      expect(c.outcome, isA<NoIssueFound>());
    });

    test('removing: an extra one, the main one, the last one', () async {
      final c = await withPhotos(3);
      await c.removePhoto(1);
      expect([for (final p in c.photos) p.jpeg], [_jpeg(0), _jpeg(100)]);
      expect(rig.classifier.photos, hasLength(1));
      await c.removePhoto(0);
      expect(c.photo, _jpeg(100));
      expect(rig.classifier.photos.last, _jpeg(100));
      await c.removePhoto(0);
      expect(c.photos, isEmpty);
      expect(c.step, ReportStep.start);
      expect(c.canSend, isFalse);
    });

    test('taking the main photo again keeps the others', () async {
      final c = await withPhotos(2);
      rig.processor.result = _jpeg(200);
      await c.takePhoto();
      expect([for (final p in c.photos) p.jpeg], [_jpeg(200), _jpeg(50)]);
    });

    test('while one is being blurred nothing can be sent', () async {
      final c = await withPhotos(1);
      expect(c.canSend, isTrue);
      final hold = rig.processor.hold = Completer<void>();
      final adding = c.addPhotoFromCamera();
      await pumpEventQueue();
      expect(c.addingPhoto, isTrue);
      expect(c.canSend, isFalse);
      hold.complete();
      await adding;
      expect(c.canSend, isTrue);
    });

    test('blurring fails: that photo is not used, the others stay', () async {
      final c = await withPhotos(1);
      rig.processor.failNext = PhotoProcessingFailure.faceDetectionFailed;
      await c.addPhotoFromCamera();
      expect(c.photos, hasLength(1));
      expect(c.error, ReportError.photoFailed);
      expect(c.canSend, isTrue);
      expect(dir.listSync(), isEmpty);
    });

    test('sent together, each one with its own id', () async {
      final c = await withPhotos(3);
      await c.submit();
      expect(c.step, ReportStep.sent);
      final report = rig.reports.reports.values.single;
      expect(report.extraPhotoIds, hasLength(2));
      expect(rig.reports.photos[report.photoId]!.jpeg, _jpeg(0));
      expect(
        [for (final id in report.extraPhotoIds) rig.reports.photos[id]!.jpeg],
        [_jpeg(50), _jpeg(100)],
      );
    });

    test('photos changed after a failed send: a new draft', () async {
      final c = await withPhotos(2);
      rig.reports.failNextWrite = StateError('refused');
      await c.submit();
      expect(c.error, ReportError.sendFailed);
      await c.removePhoto(1);
      expect(rig.reports.discarded, hasLength(1));
      await c.submit();
      expect(rig.reports.photos, hasLength(1));
      expect(rig.reports.reports.values.single.extraPhotoIds, isEmpty);
    });
  });

  group('a photo from the gallery', () {
    test('new, with a place: the map starts there, but must be '
        'confirmed', () async {
      final c = rig.controller();
      addTearDown(c.dispose);
      rig.newGalleryPhoto(takenAt: daysAgo(1), point: _place);
      await c.addPhotoFromGallery();
      expect(rig.askedDates, isEmpty);
      expect(c.point, _place);
      expect(c.pointFromPhoto, isTrue);
      expect(rig.location.calls, 0);
      expect(c.canSend, isFalse);
      c.setPointFromMap(const LatLng(32.72, 35.58));
      expect(c.canSend, isTrue);
      expect(dir.listSync(), isEmpty);
    });

    test('without a place: starts at the phone, and must be '
        'confirmed', () async {
      final c = rig.controller();
      addTearDown(c.dispose);
      rig.newGalleryPhoto(takenAt: daysAgo(1));
      await c.addPhotoFromGallery();
      expect(c.point, isNotNull);
      expect(c.mustConfirmPlace, isTrue);
      expect(c.canSend, isFalse);
    });

    test('as an extra photo it also asks for the place, until it is '
        'removed', () async {
      final c = await withPhotos(1);
      expect(c.canSend, isTrue);
      rig.newGalleryPhoto(takenAt: daysAgo(1), point: _place);
      final before = c.point;
      await c.addPhotoFromGallery();
      expect(c.point, before);
      expect(c.canSend, isFalse);
      await c.removePhoto(1);
      expect(c.canSend, isTrue);
    });

    for (final (name, date, asks) in [
      ('6 days old', () => daysAgo(6), false),
      ('8 days old', () => daysAgo(8), true),
      ('no date', () => null, true),
      ('a date in the future', () => daysAgo(-30), true),
    ]) {
      test('$name: ${asks ? 'asks' : 'does not ask'}', () async {
        final c = rig.controller();
        addTearDown(c.dispose);
        rig.newGalleryPhoto(takenAt: date());
        await c.addPhotoFromGallery();
        expect(rig.askedDates, hasLength(asks ? 1 : 0));
        expect(c.photos, hasLength(1));
      });
    }

    test('"no": the photo is not used and its copy is deleted', () async {
      final c = rig.controller();
      addTearDown(c.dispose);
      rig
        ..newGalleryPhoto()
        ..stillThere = false;
      await c.addPhotoFromGallery();
      expect(c.photos, isEmpty);
      expect(c.error, isNull);
      expect(rig.processor.processedPaths, isEmpty);
      expect(dir.listSync(), isEmpty);
    });

    test('closed, or it does not open', () async {
      final c = rig.controller();
      addTearDown(c.dispose);
      await c.addPhotoFromGallery();
      expect(c.step, ReportStep.start);
      expect(c.error, isNull);
      rig.galleryError = StateError('x');
      await c.addPhotoFromGallery();
      expect(c.error, ReportError.galleryFailed);
    });
  });

  group('metadata', () {
    Uint8List photo(void Function(img.ExifData exif) write) {
      final image = img.Image(width: 4, height: 4);
      write(image.exif);
      return img.encodeJpg(image);
    }

    test('date and place', () {
      final read = readPhotoMetadata(
        photo((exif) {
          exif.exifIfd['DateTimeOriginal'] = '2026:12:30 08:15:01';
          exif.gpsIfd.setGpsLocation(latitude: -32.5, longitude: 35.25);
        }),
      );
      expect(read.takenAt, DateTime(2026, 12, 30, 8, 15, 1));
      expect(read.point!.latitude, closeTo(-32.5, 1e-4));
      expect(read.point!.longitude, closeTo(35.25, 1e-4));
    });

    test('missing or impossible values are no values', () {
      expect(readPhotoMetadata(photo((_) {})), noPhotoMetadata);
      expect(readPhotoMetadata(Uint8List.fromList([1, 2, 3])), noPhotoMetadata);
      final wrong = readPhotoMetadata(
        photo((exif) {
          exif.exifIfd['DateTimeOriginal'] = '0000:00:00 00:00:00';
          exif.gpsIfd.setGpsLocation(latitude: 0, longitude: 0);
        }),
      );
      expect(wrong, noPhotoMetadata);
    });

    test('the saved photo has none of it', () {
      final image = prepareImage(
        photo((exif) {
          exif.exifIfd['DateTimeOriginal'] = '2026:12:30 08:15:01';
          exif.gpsIfd.setGpsLocation(latitude: 32.5, longitude: 35.25);
        }),
      )!;
      expect(readPhotoMetadata(encodeWithinBudget(image)), noPhotoMetadata);
    });
  });

  test('an extra photo is made smaller, a small one stays', () async {
    final small = _jpeg(1);
    expect(await shrinkExtraPhoto(small), same(small));
    final random = Random(1);
    final noise = img.Image(width: 1280, height: 960);
    for (final pixel in noise) {
      final v = random.nextInt(90);
      pixel.setRgb(v, v, v);
    }
    final large = img.encodeJpg(noise, quality: 85);
    expect(large.length, greaterThan(Photo.extraTargetBytes));
    final shrunk = await shrinkExtraPhoto(large);
    expect(shrunk.length, lessThan(large.length));
    expect(img.decodeJpg(shrunk)!.width, Photo.extraLongSide);
  });

  group('leftover originals', () {
    const uuid = '0b9c5f1e-1111-4222-8333-abcdefabcdef';

    test('at the start: only photos of the camera and the picker', () async {
      final cache = Directory('${dir.path}/cache')..createSync();
      File('${cache.path}/$uuid/IMG_1.jpg').createSync(recursive: true);
      File('${cache.path}/citylens_photo_x/upright.jpg')
          .createSync(recursive: true);
      File('${cache.path}/scaled_IMG_1.jpg').createSync();
      File('${cache.path}/$uuid.jpg').createSync();
      File('${cache.path}/fm_cache/tile.png').createSync(recursive: true);
      File('${cache.path}/other.jpg').createSync();
      await deleteLeftoverPhotosIn(cache);
      expect(
        {for (final e in cache.listSync()) e.path.split(RegExp(r'[/\\]')).last},
        {'fm_cache', 'other.jpg'},
      );
    });

    test('after a choice: the large copy goes, the small one stays', () async {
      File('${dir.path}/$uuid/IMG_1.jpg').createSync(recursive: true);
      final small = File('${dir.path}/scaled_IMG_1.jpg')..createSync();
      await deletePickedOriginals(small.path);
      expect([for (final e in dir.listSync()) e.uri], [small.uri]);
    });
  });

  group('S-6 screen', () {
    testWidgets('camera, then gallery with a question, confirm, send', (
      tester,
    ) async {
      await openNewReport(tester, rig);
      await _tapText(tester, _l10n.takePhoto);
      rig.newGalleryPhoto(takenAt: daysAgo(30));
      await _tapText(tester, _l10n.galleryButton);
      expect(find.text(_l10n.oldPhotoTitle), findsOneWidget);
      await tester.tap(find.text(_l10n.oldPhotoYes));
      await tester.pumpAndSettle();
      await reveal(tester, find.text(_l10n.photosCount(2, 3)));
      expect(find.text(_l10n.makeMainPhoto), findsOneWidget);

      await reveal(tester, find.text(_l10n.confirmPlaceNotice));
      await tester.tap(find.text(sendLabel));
      await tester.pumpAndSettle();
      expect(rig.reports.submitCalls, 0);
      await _tapText(tester, _l10n.confirmPlaceButton);
      await tester.tap(find.text(_l10n.confirmLocation));
      await tester.pumpAndSettle();
      await tester.tap(find.text(sendLabel));
      await tester.pumpAndSettle();
      expect(rig.reports.writes, 1);
      expect(rig.reports.photos, hasLength(2));
    });

    testWidgets('no issue found: asked once, never blocked (FR-74)', (
      tester,
    ) async {
      rig.classifier.outcome = const NoIssueFound();
      await openNewReport(tester, rig);
      await _tapText(tester, _l10n.takePhoto);
      await _tapText(tester, 'פסולת');
      await tester.tap(find.text(sendLabel));
      await tester.pumpAndSettle();
      expect(find.text(_l10n.sendAnywayTitle), findsOneWidget);
      await tester.tap(find.text(_l10n.backToReport));
      await tester.pumpAndSettle();
      expect(rig.reports.submitCalls, 0);
      await tester.tap(find.text(sendLabel));
      await tester.pumpAndSettle();
      expect(find.text(_l10n.sendAnywayTitle), findsNothing);
      expect(rig.reports.writes, 1);
    });

    for (final language in ['he', 'ar', 'en']) {
      testWidgets('$language: three photos fit 320x568 at 130%', (
        tester,
      ) async {
        await openNewReport(tester, rig, textScale: 1.3, language: language);
        tester.view.physicalSize = const Size(320, 568) * 3;
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(Locale(language));
        await _tapText(tester, l10n.takePhoto);
        for (var i = 0; i < 2; i++) {
          await _tapText(tester, l10n.takeAnotherPhoto);
        }
        await reveal(tester, find.text(l10n.photosCount(3, 3)));
        expect(find.text(l10n.takeAnotherPhoto), findsNothing);
        await reveal(tester, find.text(l10n.mainPhotoHint));
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        expect(tester.takeException(), isNull);
      });
    }
  });

  for (final role in [UserRole.crew, UserRole.manager]) {
    testWidgets('${role.name} reports from the side menu (FR-75)', (
      tester,
    ) async {
      chosenRole.value = role;
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        CityLensApp(
          authRepository: FakeAuthRepository(),
          issueRepository: rig.reports.issues,
          photoProcessor: rig.processor,
          locationService: rig.location,
          classificationService: rig.classifier,
          reportRepository: rig.reports,
          takeReportPhoto: rig.takePhoto,
        ),
      );
      await tester.pumpAndSettle();
      await logIn(tester, '${role.name}@test.com');
      tester.state<ScaffoldState>(find.byType(Scaffold).last).openDrawer();
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(AppDrawer),
          matching: find.text(_l10n.newReportTitle),
        ),
      );
      await tester.pumpAndSettle();
      await _tapText(tester, _l10n.takePhoto);
      await tester.tap(find.text(sendLabel));
      await tester.pumpAndSettle();
      expect(rig.reports.reports.values.single.userId, '${role.name}@test.com');
      await tester.tap(find.text(_l10n.myReportsTitle));
      await tester.pumpAndSettle();
      expect(find.text(_l10n.noReportsYet), findsNothing);
    });
  }

  group('photos for the staff (FR-76)', () {
    Issue issue(FakeIssueRepository repo) => Issue(
      id: 'x',
      type: IssueType.pothole,
      severity: 3,
      status: IssueStatus.received,
      lat: 32.7,
      lng: 35.5,
      geohash: 'sv8y00000',
      priorityScore: 32,
      reportersCount: 2,
      createdAt: DateTime(2026, 12, 1),
      descriptionHe: '',
      descriptionAr: '',
      photoId: 'a1',
    );
    IssueReport report(int day, List<String> photos) =>
        (text: '', sentAt: DateTime(2026, 12, day), photoIds: photos);

    test('order: the issue, its first report, the joined ones', () {
      final reports = [
        report(5, ['c1']),
        report(3, ['b1', 'b2']),
        report(1, ['a1', 'a2']),
      ];
      final one = issue(FakeIssueRepository());
      expect(photosForStaff(reports, one), ['a1', 'a2', 'b1', 'b2', 'c1']);
      expect(photosForStaff([], one), ['a1']);
    });

    for (final language in ['he', 'en']) {
      testWidgets('$language: arrows and swipe; read only when needed', (
        tester,
      ) async {
        final repo = FakeIssueRepository();
        for (final (i, id) in ['a1', 'a2', 'b1'].indexed) {
          repo.putPhoto(
            Photo(
              id: id,
              issueId: 'x',
              takenBy: 'r',
              kind: PhotoKind.report,
              takenAt: DateTime(2026, 12, 1),
              jpeg: _jpeg(i * 40),
            ),
          );
        }
        setAppLanguage(language);
        final l10n = lookupAppLocalizations(Locale(language));
        await tester.pumpWidget(
          _Alone(
            repo: repo,
            rig: rig,
            child: IssuePhotos(
              issue: issue(repo),
              reports: Future.value([
                report(1, ['a1', 'a2']),
                report(3, ['b1']),
              ]),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.photoOf(1, 3)), findsOneWidget);
        expect(repo.photoReads, isNot(contains('b1')));
        await tester.tap(find.byTooltip(l10n.nextPhoto));
        await tester.pumpAndSettle();
        expect(find.text(l10n.photoOf(2, 3)), findsOneWidget);
        // Forward is to the left in English and to the right in Hebrew.
        await tester.fling(
          find.byType(PageView),
          Offset(language == 'he' ? 300 : -300, 0),
          1000,
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.photoOf(3, 3)), findsOneWidget);
        expect(repo.photoReads.toSet(), {'a1', 'a2', 'b1'});
        expect(repo.photoReads, hasLength(3), reason: 'each one read once');
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      });
    }

    testWidgets('one photo looks as before', (tester) async {
      final repo = FakeIssueRepository();
      await tester.pumpWidget(
        _Alone(
          repo: repo,
          rig: rig,
          child: IssuePhotos(
            issue: issue(repo),
            reports: Future.delayed(
              const Duration(milliseconds: 1),
              () => throw StateError('offline'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(PageView), findsNothing);
      expect(find.byIcon(Icons.arrow_forward), findsNothing);
    });
  });
}
