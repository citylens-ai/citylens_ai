// S-2 daily route on real data (SF-4): the open issues of the repository,
// ordered on the device, with live updates.
import 'dart:async';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/location/location_service.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/features/priority/sensitive_place.dart';
import 'package:citylens_ai/features/priority/priority_context.dart';
import 'package:citylens_ai/features/close_task/task_details_screen.dart';
import 'package:citylens_ai/features/close_task/navigate_button.dart';
import 'package:citylens_ai/features/priority/priority_line.dart';
import 'package:citylens_ai/features/daily_route/task_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_places_source.dart';
import 'fakes/fake_rain_source.dart';
import 'fakes/fake_photo_processor.dart';

/// An open pothole at ([lat], [lng]); the crew starts at 32.7101, 35.5602.
Issue _issue(
  String id,
  double lat,
  double lng, {
  IssueStatus status = IssueStatus.received,
  bool urgent = false,
}) => Issue(
  id: id,
  type: IssueType.pothole,
  severity: 3,
  status: status,
  lat: lat,
  lng: lng,
  geohash: '',
  priorityScore: 0,
  reportersCount: 1,
  createdAt: DateTime(2026, 12, 10),
  descriptionHe: 'TEST $id',
  descriptionAr: 'TEST $id',
  isUrgent: urgent,
);

// Three stops on a line going away from the start: a, b, c.
final _a = _issue('a', 32.7110, 35.5610);
final _b = _issue('b', 32.7130, 35.5630);
final _c = _issue('c', 32.7160, 35.5660);

/// Logs in as crew and lands on S-2 with [issues] in the repository.
Future<FakeIssueRepository> _openRoute(
  WidgetTester tester, {
  List<Issue> issues = const [],
  FakeLocationService? location,
  PriorityContext? priority,
  double textScale = 1.0,
}) async {
  // A tall phone, so the map, the summary and all cards fit on screen.
  tester.view.physicalSize = const Size(1080, 4200);
  tester.view.devicePixelRatio = 3.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  final repository = FakeIssueRepository();
  issues.forEach(repository.put);
  await tester.pumpWidget(
    CityLensApp(
      authRepository: FakeAuthRepository(),
      issueRepository: repository,
      photoProcessor: FakePhotoProcessor(),
      locationService: location ?? FakeLocationService(),
      priorityContext: priority,
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).at(0), 'crew@test.com');
  await tester.enterText(
    find.byType(TextFormField).at(1),
    FakeAuthRepository.testPassword,
  );
  await tester.tap(find.text('כניסה'));
  await tester.pumpAndSettle();
  return repository;
}

/// The issue ids of the task cards, in screen order.
List<String> _stopIds(WidgetTester tester) => tester
    .widgetList<TaskCard>(find.byType(TaskCard))
    .map((card) => card.issue.id)
    .toList();

List<int> _stopNumbers(WidgetTester tester) => tester
    .widgetList<TaskCard>(find.byType(TaskCard))
    .map((card) => card.number)
    .toList();

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setAppLanguage('he');
  });

  testWidgets('shows the open issues as numbered stops with a summary', (
    tester,
  ) async {
    await _openRoute(
      tester,
      // Given out of order, with a fixed issue that must not show.
      issues: [
        _c,
        _a,
        _issue('done', 32.7120, 35.5620, status: IssueStatus.fixed),
        _b,
      ],
    );

    expect(_stopIds(tester), ['a', 'b', 'c']);
    expect(_stopNumbers(tester), [1, 2, 3]);
    // "3 tasks · x km · h:mm hours" (FR-12).
    expect(find.textContaining('3 משימות'), findsOneWidget);
    expect(find.textContaining('ק"מ'), findsOneWidget);
    // The device is in the village, so no depot notice.
    expect(find.textContaining('מחסן המועצה'), findsNothing);
  });

  testWidgets('each stop explains its priority (FR-41)', (tester) async {
    await _openRoute(tester, issues: [_a]);

    // Severity 3, 1 reporter, opened on 10.12 (the days depend on today).
    expect(find.byType(PriorityLine), findsOneWidget);
    expect(find.textContaining('חומרה 3 (30) · מדווח אחד (2)'), findsOneWidget);
  });

  testWidgets('places load after the route: the line shows the school '
      '(FR-39)', (tester) async {
    final places = FakePlacesSource(
      places: const [
        SensitivePlace(
          id: 'way/1',
          type: SensitivePlaceType.school,
          lat: 32.7113,
          lng: 35.5610,
        ),
      ],
    )..hold = Completer<void>();
    final priority = PriorityContext(places: places);
    addTearDown(priority.dispose);
    await _openRoute(tester, issues: [_a, _b], priority: priority);
    expect(find.textContaining("מ' מבית ספר"), findsNothing);

    places.hold!.complete();
    await tester.pumpAndSettle();

    // a is about 33 m from the school; b is far.
    expect(find.textContaining("33 מ' מבית ספר (8)"), findsOneWidget);
    expect(places.calls, 1);
  });

  testWidgets('rain tomorrow: potholes show it; the menu credits '
      'Open-Meteo', (tester) async {
    final priority = PriorityContext(rain: FakeRainSource(mm: 5));
    addTearDown(priority.dispose);
    await _openRoute(tester, issues: [_a], priority: priority);

    expect(find.textContaining('גשם מחר (5)'), findsOneWidget);

    tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
    await tester.pumpAndSettle();
    expect(find.text('נתוני מזג אוויר: Open-Meteo.com'), findsOneWidget);
  });

  testWidgets('S-5 explains the priority of an open task only', (tester) async {
    await _openRoute(tester, issues: [_a]);
    await tester.tap(find.byKey(const ValueKey('a')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(TaskDetailsScreen),
        matching: find.byType(PriorityLine),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping a stop opens S-5 with that issue', (tester) async {
    await _openRoute(tester, issues: [_a, _b]);

    await tester.tap(find.byKey(const ValueKey('b')));
    await tester.pumpAndSettle();

    expect(find.byType(TaskDetailsScreen), findsOneWidget);
    expect(find.text('TEST b'), findsOneWidget);
  });

  testWidgets('S-5 of an open task has "Navigate to task" (FR-14)', (
    tester,
  ) async {
    await _openRoute(tester, issues: [_a]);
    await tester.tap(find.byKey(const ValueKey('a')));
    await tester.pumpAndSettle();

    expect(find.byType(NavigateButton), findsOneWidget);
  });

  testWidgets('the last task stays above the navigation bar', (tester) async {
    await _openRoute(
      tester,
      issues: [
        for (var i = 0; i < 8; i++)
          _issue('n$i', 32.7110 + i * 0.001, 35.5610 + i * 0.001),
      ],
    );
    // A normal phone with a 48 px three-button bar over the app.
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.padding = const FakeViewPadding(bottom: 48 * 3);
    tester.view.viewPadding = const FakeViewPadding(bottom: 48 * 3);
    await tester.pumpAndSettle();
    // The list builds its cards lazily, so its end moves: drag a few times.
    for (var i = 0; i < 8; i++) {
      // From the lower part: a drag on the map moves the map.
      await tester.dragFrom(const Offset(180, 650), const Offset(0, -600));
      await tester.pumpAndSettle();
    }

    final last = find.byType(TaskCard).last;
    expect(tester.widget<TaskCard>(last).number, 8);
    expect(tester.getRect(last).bottom, lessThanOrEqualTo(2340 / 3 - 48));
  });

  testWidgets('no open issues: an empty message, no map', (tester) async {
    await _openRoute(tester);

    expect(find.text('אין משימות פתוחות'), findsOneWidget);
    expect(find.byType(TaskCard), findsNothing);
  });

  testWidgets('no location: the route starts at the depot, with a notice', (
    tester,
  ) async {
    await _openRoute(
      tester,
      issues: [_a, _b],
      location: FakeLocationService(failure: LocationFailure.permissionDenied),
    );

    expect(find.textContaining('מחסן המועצה'), findsOneWidget);
    expect(_stopIds(tester), hasLength(2));
  });

  testWidgets('far from the village (over 20 km): starts at the depot', (
    tester,
  ) async {
    await _openRoute(
      tester,
      issues: [_a],
      // The emulator's default location, in California.
      location: FakeLocationService(
        location: const DeviceLocation(
          LatLng(37.4220, -122.0841),
          accuracyMeters: 5,
        ),
      ),
    );

    expect(find.textContaining('מחסן המועצה'), findsOneWidget);
  });

  testWidgets('live: a closed issue leaves, an urgent one becomes stop 1', (
    tester,
  ) async {
    final repository = await _openRoute(tester, issues: [_a, _b, _c]);
    expect(_stopIds(tester), ['a', 'b', 'c']);

    // Someone closes b (another crew phone or S-5).
    repository.put(_issue('b', 32.7130, 35.5630, status: IssueStatus.fixed));
    await tester.pumpAndSettle();
    expect(_stopIds(tester), ['a', 'c']);
    expect(find.textContaining('2 משימות'), findsOneWidget);

    // The manager marks c urgent (S-8): urgent issues come first.
    await repository.setUrgent('c', urgent: true);
    await tester.pumpAndSettle();
    expect(_stopIds(tester), ['c', 'a']);
    expect(_stopNumbers(tester), [1, 2]);
  });

  testWidgets('refresh reads the location again', (tester) async {
    final location = FakeLocationService();
    await _openRoute(tester, issues: [_a], location: location);
    final before = location.calls;

    await tester.tap(find.byTooltip('רענון המסלול'));
    await tester.pumpAndSettle();

    expect(location.calls, before + 1);
  });

  for (final language in ['he', 'ar', 'en']) {
    testWidgets('S-2 at 130% text in $language', (tester) async {
      await _openRoute(
        tester,
        issues: [_a, _b, _c],
        location: FakeLocationService(failure: LocationFailure.timeout),
        textScale: 1.3,
      );
      setAppLanguage(language);
      await tester.pumpAndSettle();

      // The list is lazy: scroll down to the last card (no overflow on the way).
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('c')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(PriorityLine), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  }
}
