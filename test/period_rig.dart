// The metrics tab with a fixed clock, for the tests and the pictures of SF-27.

import 'package:citylens_ai/features/ops_room/metrics_tab.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final DateTime periodNow = DateTime(2027, 1, 20, 12);

Issue periodIssue(
  String id,
  DateTime createdAt, {
  IssueStatus status = IssueStatus.received,
  DateTime? closedAt,
  bool noRepair = false,
}) => Issue(
  id: id,
  type: IssueType.pothole,
  severity: 3,
  status: status,
  lat: 32.7,
  lng: 35.5,
  geohash: '',
  priorityScore: 0,
  reportersCount: 1,
  createdAt: createdAt,
  closedAt: closedAt,
  noRepair: noRepair,
  descriptionHe: 'TEST',
  descriptionAr: 'TEST',
);

/// In the last 30 days: 4 opened, 2 fixed (after 4 days and 1 day), 1 closed
/// without a repair.
final List<Issue> periodIssues = [
  periodIssue(
    'a',
    DateTime(2026, 12, 29, 9),
    status: IssueStatus.fixed,
    closedAt: DateTime(2027, 1, 2, 9),
  ),
  periodIssue(
    'b',
    DateTime(2027, 1, 15, 9),
    status: IssueStatus.fixed,
    closedAt: DateTime(2027, 1, 16, 9),
  ),
  periodIssue(
    'c',
    DateTime(2026, 11, 1),
    status: IssueStatus.fixed,
    closedAt: DateTime(2027, 1, 18, 9),
    noRepair: true,
  ),
  periodIssue('d', DateTime(2027, 1, 19)),
  periodIssue('e', DateTime(2027, 1, 20, 8)),
];

Widget periodApp({
  List<Issue>? issues,
  String language = 'he',
  ThemeMode mode = ThemeMode.light,
  DateTime Function()? clock,
}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: buildLightTheme(),
  darkTheme: buildDarkTheme(),
  themeMode: mode,
  locale: Locale(language),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: const [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  home: DefaultTabController(
    length: 2,
    initialIndex: 1,
    child: Scaffold(
      body: SafeArea(
        child: TabBarView(
          children: [
            const SizedBox(),
            MetricsTab(
              issues: issues ?? periodIssues,
              clock: clock ?? () => periodNow,
            ),
          ],
        ),
      ),
    ),
  ),
);

Future<void> pumpPeriodTab(
  WidgetTester tester, {
  required Size size,
  double textScale = 1,
  double pixelRatio = 1,
  String language = 'he',
  ThemeMode mode = ThemeMode.light,
  List<Issue>? issues,
  DateTime Function()? clock,
}) async {
  tester.view.devicePixelRatio = pixelRatio;
  tester.view.physicalSize = size * pixelRatio;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(
    periodApp(issues: issues, language: language, mode: mode, clock: clock),
  );
  await tester.pumpAndSettle();
}
