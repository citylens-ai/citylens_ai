// The coverage map (SF-15, FR-37): which areas a drive saves, and the layer
// of the ops room.

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/coverage/coverage_layer.dart';
import 'package:citylens_ai/features/coverage/coverage_repository.dart';
import 'package:citylens_ai/features/coverage/drive_coverage.dart';
import 'package:citylens_ai/features/drive_mode/drive_camera.dart';
import 'package:citylens_ai/features/drive_mode/drive_controller.dart';
import 'package:citylens_ai/features/ops_room/ops_issues_map.dart';
import 'package:citylens_ai/features/report/geohash.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'contrast_test.dart' show expectReadable;
import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fakes/fake_coverage_repository.dart';
import 'fakes/fake_drive.dart';
import 'fakes/fake_photo_processor.dart';
import 'fakes/map_cache.dart';
import 'widget_test.dart' show logIn;

String _cell(LatLng p) =>
    encodeGeohash(p.latitude, p.longitude, precision: mergeCellPrecision);

CoverageCell _scanned(int daysAgo, {int east = 0}) {
  final now = DateTime.now();
  return CoverageCell(
    geohash: encodeGeohash(32.711, 35.561 + east * 0.0014, precision: 7),
    lastScannedAt: DateTime(now.year, now.month, now.day - daysAgo, 12),
  );
}

Issue _issue() => Issue(
  id: 'i',
  type: IssueType.pothole,
  severity: 3,
  status: IssueStatus.received,
  lat: 32.711,
  lng: 35.561,
  geohash: '',
  priorityScore: 0,
  reportersCount: 1,
  createdAt: DateTime(2026, 12, 10),
  descriptionHe: 'TEST',
  descriptionAr: 'TEST',
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('a cell', () {
    test('its middle is in it, and its edges are where the next begins', () {
      for (final (lat, lng) in [
        (32.7101, 35.5602),
        (-12.3, -70.9),
        (0.0, 0.0),
      ]) {
        final hash = encodeGeohash(lat, lng, precision: 7);
        final cell = cellOf(hash)!;
        expect(encodeGeohash(cell.lat, cell.lng, precision: 7), hash);
        expect((lat - cell.lat).abs(), lessThanOrEqualTo(cell.height / 2));
        expect((lng - cell.lng).abs(), lessThanOrEqualTo(cell.width / 2));
        for (final part in [0.49, -0.49]) {
          expect(
            encodeGeohash(
              cell.lat + part * cell.height,
              cell.lng + part * cell.width,
              precision: 7,
            ),
            hash,
          );
        }
        expect(
          encodeGeohash(cell.lat + 0.51 * cell.height, cell.lng, precision: 7),
          isNot(hash),
        );
      }
    });

    test('other texts are not cells', () {
      for (final text in ['', 'sv8', 'sv8wrqfm', 'sv8wrqa', 'SV8WRQF']) {
        expect(cellOf(text), isNull, reason: text);
      }
    });
  });

  test('the age counts whole days: 7 and 8, 14 and 15', () {
    final now = DateTime(2027, 1, 20, 0, 5);
    CoverageAge age(int day, int hour) =>
        CoverageAge.of(DateTime(2027, 1, day, hour), now);
    expect(age(20, 0), CoverageAge.recent);
    expect(age(13, 0), CoverageAge.recent); // 7 days
    expect(age(12, 23), CoverageAge.aging); // 8 days
    expect(age(6, 0), CoverageAge.aging); // 14 days
    expect(age(5, 23), CoverageAge.old); // 15 days
    expect(CoverageAge.of(DateTime(2027, 1, 21), now), CoverageAge.recent);
  });

  group('a drive', () {
    late DriveRig rig;
    late DriveController drive;
    bool isOver = false;

    Future<void> settle() => Future<void>.delayed(Duration.zero);

    Future<void> begin() async {
      rig = DriveRig();
      isOver = false;
      drive = DriveController(rig.services)..start();
      addTearDown(() {
        if (!isOver) drive.dispose();
      });
      await settle();
      rig.fix(point: rig.onRoad);
    }

    Future<void> end() async {
      isOver = true;
      drive.dispose();
      await settle();
    }

    test('saves every area it passed once, together, at its end', () async {
      await begin();
      final expected = {_cell(rig.onRoad)};
      for (var i = 0; i < 50; i++) {
        await rig.drive(10);
        expected.add(_cell(rig.onRoad));
      }
      expect(rig.coverage.tries, 0);
      await end();
      expect(expected.length, greaterThan(3));
      expect(rig.coverage.saved, [expected]);
    });

    test('an area is saved once per drive, also after a pause', () async {
      await begin();
      await rig.drive(60);
      drive.pause();
      await settle();
      final first = rig.coverage.saved.single;
      await drive.resume();
      for (var i = 0; i < 3; i++) {
        rig.fix(point: DriveRig.place);
        rig.fix(point: rig.onRoad, afterSeconds: 10);
      }
      await end();
      expect(
        rig.coverage.saved
            .skip(1)
            .expand((cells) => cells)
            .toSet()
            .intersection(first),
        isEmpty,
      );
    });

    test('standing saves nothing', () async {
      await begin();
      rig.stand();
      await end();
      expect(rig.coverage.tries, 0);
    });

    test('a rough position and a jump save nothing', () async {
      await begin();
      await rig.drive(60);
      const far = LatLng(32.75, 35.60);
      const rough = LatLng(32.7125, 35.5602);
      rig.fix(point: far, speed: 10);
      rig.fix(point: rough, speed: 10, accuracy: 60, afterSeconds: 20);
      await end();
      final saved = rig.coverage.saved.single;
      expect(saved, isNot(contains(_cell(far))));
      expect(saved, isNot(contains(_cell(rough))));
    });

    test('without photos nothing counts as scanned', () async {
      rig = DriveRig();
      rig.camera.problem = DriveCameraProblem.failed;
      drive = DriveController(rig.services)..start();
      await settle();
      await rig.drive(300);
      await end();
      expect(rig.coverage.tries, 0);
    });
  });

  group('saving', () {
    late FakeCoverageRepository repository;
    late DateTime now;
    late DriveCoverage coverage;

    setUp(() {
      repository = FakeCoverageRepository();
      now = DateTime(2027, 1, 3, 8);
      coverage = DriveCoverage(repository, clock: () => now)
        ..passed([DriveRig.place]);
    });

    testWidgets('without a connection: tries again, then it works', (
      tester,
    ) async {
      repository.problem = Exception('offline');
      await coverage.save();
      expect(repository.saved, isEmpty);
      repository.problem = null;
      await tester.pump(DriveCoverage.retryEvery);
      expect(repository.saved, [
        {_cell(DriveRig.place)},
      ]);
      await tester.pump(const Duration(hours: 1));
      expect(repository.tries, 2);
    });

    testWidgets('gives up after a while: a late time would be wrong', (
      tester,
    ) async {
      repository.problem = Exception('offline');
      await coverage.save();
      now = now.add(DriveCoverage.giveUpAfter);
      await tester.pump(DriveCoverage.retryEvery);
      repository.problem = null;
      await tester.pump(const Duration(hours: 1));
      await coverage.save();
      expect(repository.tries, 2);
      expect(repository.saved, isEmpty);
    });

    test('a refusal is not tried again', () async {
      repository.problem = const CoverageRefused();
      await coverage.save();
      coverage.passed([const LatLng(32.75, 35.6)]);
      await coverage.save();
      expect(repository.tries, 1);
    });

    test('a very long drive is saved in parts', () async {
      coverage.passed([
        for (var i = 0; i < DriveCoverage.cellsPerWrite; i++)
          LatLng(31 + i * 0.002, 35),
      ]);
      await coverage.save();
      expect(repository.saved.map((part) => part.length), [
        DriveCoverage.cellsPerWrite,
        1,
      ]);
    });
  });

  group('S-8', () {
    setUpAll(mockMapCache);

    late FakeCoverageRepository repository;
    late AppLocalizations l10n;

    Future<void> open(
      WidgetTester tester, {
      List<CoverageCell> cells = const [],
      bool hasIssue = true,
      ThemeMode mode = ThemeMode.light,
    }) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = const Size(360, 640) * 3;
      addTearDown(tester.view.reset);
      setAppLanguage('he');
      appAppearance.value = mode;
      addTearDown(() => appAppearance.value = ThemeMode.system);
      l10n = lookupAppLocalizations(const Locale('he'));
      repository = FakeCoverageRepository(cells);
      final issues = FakeIssueRepository();
      if (hasIssue) issues.put(_issue());
      await tester.pumpWidget(
        CityLensApp(
          authRepository: FakeAuthRepository(),
          issueRepository: issues,
          photoProcessor: FakePhotoProcessor(),
          coverage: repository,
        ),
      );
      await tester.pumpAndSettle();
      await logIn(tester, 'manager@test.com', loginLabel: l10n.login);
    }

    Future<void> show(WidgetTester tester, String text) async {
      await tester.scrollUntilVisible(
        find.text(text),
        100,
        scrollable: find
            .descendant(
              of: find.byType(ListView).first,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
    }

    Future<void> toggle(WidgetTester tester) async {
      await show(tester, l10n.coverageTitle);
      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
    }

    testWidgets('off at first, and nothing is read; on and off again', (
      tester,
    ) async {
      await open(
        tester,
        cells: [_scanned(0), _scanned(10, east: 1), _scanned(30, east: 2)],
      );
      expect(repository.listeners, 0);
      expect(find.byType(CoverageLayer, skipOffstage: false), findsNothing);

      await toggle(tester);
      expect(repository.listeners, 1);
      final map = find.byType(OpsIssuesMap, skipOffstage: false);
      expect(map, findsOneWidget);
      final layer = tester.widget<PolygonLayer>(
        find.byType(PolygonLayer, skipOffstage: false),
      );
      expect(layer.polygons, hasLength(3));
      // Three colors and three frames.
      expect({for (final p in layer.polygons) p.color}, hasLength(3));
      expect({for (final p in layer.polygons) p.pattern}, hasLength(3));
      for (final text in [
        l10n.coverageRecent(1),
        l10n.coverageAging(1),
        l10n.coverageOld(1),
        l10n.coverageNever,
      ]) {
        await show(tester, text);
      }

      await toggle(tester);
      expect(repository.listeners, 0);
      expect(find.byType(CoverageLayer, skipOffstage: false), findsNothing);
      expect(find.text(l10n.coverageNever, skipOffstage: false), findsNothing);
    });

    testWidgets('no area yet: an explanation, and then the first one', (
      tester,
    ) async {
      await open(tester);
      await toggle(tester);
      await show(tester, l10n.coverageEmpty);
      repository.show([_scanned(0)]);
      await tester.pumpAndSettle();
      expect(find.text(l10n.coverageEmpty), findsNothing);
      await show(tester, l10n.coverageRecent(1));
    });

    testWidgets('no issues: the areas are still on a map', (tester) async {
      await open(tester, cells: [_scanned(3)], hasIssue: false);
      expect(find.byType(OpsIssuesMap), findsNothing);
      await toggle(tester);
      expect(find.byType(CoverageLayer, skipOffstage: false), findsOneWidget);
    });

    testWidgets('a failure is not "no areas", and can be tried again', (
      tester,
    ) async {
      await open(tester, cells: [_scanned(3)]);
      repository.readProblem = Exception('refused');
      await toggle(tester);
      await show(tester, l10n.coverageLoadError);
      expect(find.text(l10n.coverageEmpty), findsNothing);
      repository.readProblem = null;
      await show(tester, l10n.tryAgain);
      await tester.tap(find.text(l10n.tryAgain));
      await tester.pumpAndSettle();
      await show(tester, l10n.coverageRecent(1));
    });

    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('readable, ${mode.name}', (tester) async {
        await open(tester, cells: [_scanned(0)], mode: mode);
        await toggle(tester);
        await show(tester, l10n.coverageNever);
        await expectReadable(tester, 'the legend');
      });
    }
  });
}
