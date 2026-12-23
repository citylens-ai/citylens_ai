// The maps with several markers (S-2, S-8) open with every marker fully
// visible: inside the map, and not under the OpenStreetMap credit.

import 'package:citylens_ai/features/close_task/issue_location_map.dart';
import 'package:citylens_ai/features/daily_route/route_map.dart';
import 'package:citylens_ai/features/daily_route/route_planner.dart';
import 'package:citylens_ai/features/daily_route/stop_badge.dart';
import 'package:citylens_ai/features/ops_room/ops_issues_map.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/theme.dart';
import 'package:citylens_ai/widgets/markers_map.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

const _center = LatLng(32.71, 35.56);

/// A point [north] and [east] metres from the centre.
LatLng at(double north, double east) => LatLng(
  _center.latitude + north / 111320,
  _center.longitude + east / 93680, // one degree at latitude 32.7
);

Issue _issue(int i, LatLng point) => Issue(
  id: 'issue-$i',
  type: IssueType.values[i % IssueType.values.length],
  severity: i % 5 + 1,
  status: IssueStatus.received,
  lat: point.latitude,
  lng: point.longitude,
  geohash: 's',
  priorityScore: 10,
  reportersCount: 1,
  createdAt: DateTime(2026, 12),
  descriptionHe: '',
  descriptionAr: '',
  isUrgent: i.isOdd,
);

/// Marker positions, by name of the case.
final Map<String, List<LatLng>> _cases = {
  'one marker': [at(0, 0)],
  'two at the same place': [at(0, 0), at(0, 0)],
  'close together (10 m)': [at(0, 0), at(-10, 0), at(0, 10)],
  'north to south': [at(500, 0), at(-500, 0)],
  'east to west': [at(0, 500), at(0, -500)],
  'corners of the village': [
    at(900, -900),
    at(900, 900),
    at(-900, -900),
    at(-900, 900),
  ],
  'far apart (40 km)': [at(20000, -15000), at(-20000, 15000)],
  'fifteen stops': [
    for (var i = 0; i < 15; i++) at(-700 + i * 100, (i * 370) % 1100 - 550),
  ],
};

Widget _opsMap(List<LatLng> points) => OpsIssuesMap(
  issues: [for (final (i, p) in points.indexed) _issue(i, p)],
  onIssueTap: (_) {},
);

/// The start is the first point, so it is a marker of the map too.
Widget _routeMap(List<LatLng> points, {double height = 220}) => RouteMap(
  plan: planRoute(RouteStart(points.first, fromDepot: false), [
    for (final (i, p) in points.indexed) _issue(i, p),
  ]),
  onStopTap: (_) {},
  height: height,
);

Future<void> _show(
  WidgetTester tester,
  Widget map, {
  String language = 'he',
  double textScale = 1,
  double width = 360,
}) async {
  tester.view.physicalSize = Size(width * 3, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      locale: Locale(language),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Scaffold(
        body: ListView(padding: const EdgeInsets.all(16), children: [map]),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

/// The box of the credit, with its padding.
Rect _credit(WidgetTester tester) => tester.getRect(
  find
      .ancestor(
        of: find.textContaining('OpenStreetMap'),
        matching: find.byType(ColoredBox),
      )
      .first,
);

/// Checks every marker, and returns how many there are. FlutterMap does not
/// build a marker that is off the map, so the count matters too.
int _expectMarkersVisible(WidgetTester tester) {
  final map = tester.getRect(find.byType(FlutterMap));
  final credit = _credit(tester);
  final markers = find.descendant(
    of: find.byType(MarkerLayer),
    matching: find.byWidgetPredicate(
      (w) => w is GestureDetector || w is StopBadge || w is CircleAvatar,
    ),
  );
  for (final element in markers.evaluate()) {
    final box = element.renderObject! as RenderBox;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    expect(map.expandToInclude(rect), map, reason: '$rect is cut by $map');
    expect(rect.overlaps(credit), isFalse, reason: '$rect is under $credit');
  }
  return markers.evaluate().length;
}

void main() {
  for (final MapEntry(key: name, value: points) in _cases.entries) {
    testWidgets('S-8: $name', (tester) async {
      await _show(tester, _opsMap(points));
      expect(_expectMarkersVisible(tester), points.length);
    });

    testWidgets('S-2: $name', (tester) async {
      await _show(tester, _routeMap(points));
      // Each stop is a GestureDetector with a StopBadge, plus the start.
      expect(_expectMarkersVisible(tester), points.length * 2 + 1);
    });
  }

  for (final language in ['he', 'ar', 'en']) {
    testWidgets('130% text on a narrow phone, $language', (tester) async {
      final points = _cases['corners of the village']!;
      await _show(
        tester,
        _opsMap(points),
        language: language,
        textScale: 1.3,
        width: 320,
      );
      expect(_expectMarkersVisible(tester), points.length);
      await _show(
        tester,
        _routeMap(points),
        language: language,
        textScale: 1.3,
        width: 320,
      );
      expect(_expectMarkersVisible(tester), points.length * 2 + 1);
    });
  }

  testWidgets('an issue that arrives later is fitted too', (tester) async {
    await _show(tester, _opsMap([at(0, 0), at(50, 0)]));
    final points = [at(0, 0), at(50, 0), at(-3000, 1000)];
    await _show(tester, _opsMap(points));
    expect(_expectMarkersVisible(tester), points.length);
  });

  testWidgets('a map that gets lower fits its markers again', (tester) async {
    final points = _cases['corners of the village']!;
    await _show(tester, _routeMap(points, height: 420));
    // For example the depot notice appeared under the map of S-2.
    await _show(tester, _routeMap(points, height: 180));
    await tester.pump();
    expect(_expectMarkersVisible(tester), points.length * 2 + 1);
  });

  testWidgets('a map the user moved stays where it is', (tester) async {
    await _show(tester, _opsMap([at(0, 0), at(300, 0)]));
    await tester.drag(find.byType(FlutterMap), const Offset(80, 0));
    await tester.pumpAndSettle();
    final before = tester.getCenter(find.byType(GestureDetector).last);
    await _show(tester, _opsMap([at(0, 0), at(300, 0), at(-3000, 0)]));
    expect(
      find
          .byType(GestureDetector)
          .evaluate()
          .map((e) => (e.renderObject! as RenderBox).localToGlobal(Offset.zero))
          .any((o) => (o + const Offset(24, 24) - before).distance < 1),
      isTrue,
    );
  });

  testWidgets('S-5: the pin is inside the map, above the credit', (
    tester,
  ) async {
    await _show(tester, const IssueLocationMap(lat: 32.71, lng: 35.56));
    final map = tester.getRect(find.byType(FlutterMap));
    final pin = tester.getRect(find.byIcon(Icons.location_on));
    expect(map.expandToInclude(pin), map);
    expect(pin.overlaps(_credit(tester)), isFalse);
    expect(find.byType(MarkersMap), findsNothing);
  });
}
