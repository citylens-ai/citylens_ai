// The layout of the ops room S-8 (SF-6): whole titles, large text, touch
// targets, small phones, the marks of an urgent issue, and a chart that shows
// only what was really counted.
//
// Drawn with the fonts of a phone, like crew_layout_test.dart.

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/features/appearance/appearance_button.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/coverage/coverage_repository.dart';
import 'package:citylens_ai/features/ops_room/issue_card.dart';
import 'package:citylens_ai/features/ops_room/open_by_type_chart.dart';
import 'package:citylens_ai/features/ops_room/ops_issues_map.dart';
import 'package:citylens_ai/features/ops_room/period_section.dart';
import 'package:citylens_ai/features/ops_room/severity_badge.dart';
import 'package:citylens_ai/features/ops_room/sideways_row.dart';
import 'package:citylens_ai/features/ops_room/urgent_badge.dart';
import 'package:citylens_ai/features/report/status_chip.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/l10n/labels.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/theme.dart';
import 'package:citylens_ai/widgets/issue_type_icon.dart';
import 'package:citylens_ai/widgets/plain_header.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fakes/fake_coverage_repository.dart';
import 'fakes/fake_photo_processor.dart';
import 'fakes/map_cache.dart';
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show logIn;

const _small = Size(360, 640);
const _smallest = Size(320, 568);

Issue _issue(
  int i, {
  IssueType type = IssueType.brokenSidewalk, // the longest name
  bool urgent = false,
  int severity = 3,
  IssueStatus status = IssueStatus.received,
}) => Issue(
  id: 'i$i',
  type: type,
  severity: severity,
  status: status,
  lat: 32.7110 + i * 0.001,
  lng: 35.5610 + i * 0.001,
  geohash: '',
  priorityScore: 0,
  reportersCount: 14,
  createdAt: DateTime(2026, 12, 10),
  descriptionHe: 'TEST',
  descriptionAr: 'TEST',
  isUrgent: urgent,
);

final _issues = [
  _issue(0, urgent: true, severity: 5, status: IssueStatus.planned),
  _issue(1),
  _issue(2),
  _issue(3, type: IssueType.pothole),
];

Future<AppLocalizations> _open(
  WidgetTester tester, {
  Size size = _small,
  double textScale = 1,
  String language = 'he',
  List<Issue>? issues,
  CoverageRepository? coverage,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  // The status bar and the three-button bar of Android.
  const bars = FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
  tester.view.padding = bars;
  tester.view.viewPadding = bars;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  setAppLanguage(language);
  final repository = FakeIssueRepository();
  (issues ?? _issues).forEach(repository.put);
  await tester.pumpWidget(
    CityLensApp(
      authRepository: FakeAuthRepository(),
      issueRepository: repository,
      photoProcessor: FakePhotoProcessor(),
      coverage: coverage,
    ),
  );
  await tester.pumpAndSettle();
  final l10n = lookupAppLocalizations(Locale(language));
  await logIn(tester, 'manager@test.com', loginLabel: l10n.login);
  return l10n;
}

/// The text is drawn whole: inside the screen, on one line, without "…".
void _expectWhole(WidgetTester tester, Finder finder) {
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  expect(paragraph.didExceedMaxLines, isFalse);
  expect(
    paragraph.getMaxIntrinsicWidth(double.infinity),
    lessThanOrEqualTo(paragraph.size.width + 0.5),
  );
  final rect = tester.getRect(finder);
  expect(rect.left, greaterThanOrEqualTo(0));
  expect(rect.right, lessThanOrEqualTo(tester.view.physicalSize.width / 3));
}

/// Like [_expectWhole], but it may take more lines: no word is cut, and a
/// line ends only between words.
void _expectWholeWords(WidgetTester tester, Finder finder) {
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  expect(paragraph.didExceedMaxLines, isFalse);
  final painter = TextPainter(
    text: paragraph.text,
    textDirection: paragraph.textDirection,
    textScaler: paragraph.textScaler,
  );
  for (final word in paragraph.text.toPlainText().split(' ')) {
    painter
      ..text = TextSpan(text: word, style: paragraph.text.style)
      ..layout();
    expect(
      painter.width,
      lessThanOrEqualTo(paragraph.size.width + 0.5),
      reason: word,
    );
  }
  painter.dispose();
}

/// Texts of at least 16 px (before the phone's text size; only the licence
/// line of OpenStreetMap is smaller), and large touch targets.
Future<void> _expectGood(WidgetTester tester) async {
  for (final element in find.byType(RichText).evaluate()) {
    final text = (element.widget as RichText).text;
    final plain = text.toPlainText();
    if (plain.contains('OpenStreetMap')) continue;
    text.visitChildren((span) {
      if (span.style?.fontFamily == 'MaterialIcons') return true;
      final size = span.style?.fontSize;
      if (size != null) expect(size, greaterThanOrEqualTo(16), reason: plain);
      return true;
    });
  }
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  expect(tester.takeException(), isNull);
}

/// The vertical list of the tab. A drag could land on the map and move it.
Future<void> _scrollToEnd(WidgetTester tester) async {
  final position = tester
      .state<ScrollableState>(
        find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      )
      .position;
  position.jumpTo(position.maxScrollExtent);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(mockMapCache);
  setUpAll(loadPhoneFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appAppearance.value = ThemeMode.light;
  });
  tearDown(() {
    appAppearance.value = ThemeMode.system;
    setAppLanguage('he');
  });

  for (final language in ['he', 'ar', 'en']) {
    for (final (size, scale) in [
      (_small, 1.0),
      (_small, 1.3),
      (_smallest, 1.3),
    ]) {
      final name =
          '$language ${size.width.toInt()}x${size.height.toInt()}, '
          'text x$scale';

      testWidgets('$name: the live map', (tester) async {
        final l10n = await _open(
          tester,
          size: size,
          textScale: scale,
          language: language,
        );
        _expectWhole(
          tester,
          find.descendant(
            of: find.byType(PlainHeader),
            matching: find.text(l10n.dashboardTitle),
          ),
        );
        expect(find.byType(AppearanceButton), findsOneWidget);
        for (final tab in [l10n.tabLiveMap, l10n.tabStatus, l10n.tabMetrics]) {
          _expectWholeWords(tester, find.text(tab));
        }
        await _expectGood(tester);
        await _scrollToEnd(tester);
        expect(find.byType(IssueCard), findsWidgets);
        await _expectGood(tester);
      });

      testWidgets('$name: the sheet of an issue', (tester) async {
        final l10n = await _open(
          tester,
          size: size,
          textScale: scale,
          language: language,
          issues: [_issues.first],
        );
        await _scrollToEnd(tester);
        await tester.tap(find.byType(IssueCard));
        await tester.pumpAndSettle();
        expect(find.text(l10n.cancelUrgentAction), findsOneWidget);
        await _expectGood(tester);
        await tester.ensureVisible(find.text(l10n.taskDetailsTitle));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.taskDetailsTitle));
        await tester.pumpAndSettle();
        expect(find.byType(OpsIssuesMap), findsNothing); // S-5 is open
      });

      testWidgets('$name: status and tasks', (tester) async {
        final l10n = await _open(
          tester,
          size: size,
          textScale: scale,
          language: language,
        );
        await tester.tap(find.text(l10n.tabStatus));
        await tester.pumpAndSettle();
        expect(find.text(l10n.sectionReceivedHint), findsOneWidget);
        await _expectGood(tester);
        await tester.scrollUntilVisible(
          find.text(l10n.sectionPlannedHint),
          100,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await _expectGood(tester);
        await _scrollToEnd(tester);
        expect(find.byType(IssueCard), findsWidgets);
        await _expectGood(tester);
      });

      testWidgets('$name: the metrics', (tester) async {
        final l10n = await _open(
          tester,
          size: size,
          textScale: scale,
          language: language,
        );
        await tester.tap(find.text(l10n.tabMetrics));
        await tester.pumpAndSettle();
        await _expectGood(tester);
        await _scrollToEnd(tester);
        // The section for a period (SF-27) is the last one.
        expect(find.byType(PeriodSection), findsOneWidget);
        await _expectGood(tester);
        await tester.scrollUntilVisible(
          find.byType(OpenByTypeChart),
          -100,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await _expectGood(tester);
        await tester.scrollUntilVisible(
          find.text(l10n.trendTitle),
          -100,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await _expectGood(tester);
      });
    }
  }

  testWidgets('an issue card shows the severity, status, reporters and, when '
      'urgent, the terracotta border and badge', (tester) async {
    await _open(tester, size: const Size(360, 1400));
    final semantics = tester.ensureSemantics();
    final cards = find.byType(IssueCard);
    expect(cards, findsNWidgets(4));
    BorderSide side(int i) {
      final card = tester.widget<Card>(
        find.descendant(of: cards.at(i), matching: find.byType(Card)),
      );
      return (card.shape! as RoundedRectangleBorder).side;
    }

    Finder inCard(int i, Finder matching) =>
        find.descendant(of: cards.at(i), matching: matching);

    final colors = buildLightTheme().extension<AppColors>()!;
    expect(side(0).color, colors.urgentAccent);
    expect(side(1).color, colors.cardBorder);
    expect(inCard(0, find.byType(UrgentBadge)), findsOneWidget);
    expect(inCard(1, find.byType(UrgentBadge)), findsNothing);
    for (var i = 0; i < 4; i++) {
      expect(inCard(i, find.byType(SeverityBadge)), findsOneWidget);
      expect(inCard(i, find.byType(StatusChip)), findsOneWidget);
      expect(inCard(i, find.text('14 מדווחים')), findsOneWidget);
    }
    // Spoken as "severity 5", not only "5".
    expect(tester.getSemantics(cards.first).label, contains('חומרה 5'));
    semantics.dispose();
  });

  testWidgets('markers from the bottom to the top: by severity, then the '
      'urgent ones by severity', (tester) async {
    await _open(
      tester,
      issues: [
        _issue(0, severity: 4),
        _issue(1, severity: 5, urgent: true),
        _issue(2, severity: 2),
        _issue(3, severity: 1, urgent: true),
        _issue(4, severity: 5),
        _issue(5, severity: 3),
      ],
    );
    final markers = find.descendant(
      of: find.byType(OpsIssuesMap),
      matching: find.byWidgetPredicate(
        (w) => w is Text && RegExp(r'^[1-5]$').hasMatch(w.data ?? ''),
      ),
    );
    // In the order they are painted: the last one is on top.
    expect(
      [for (final text in tester.widgetList<Text>(markers)) text.data],
      ['2', '3', '4', '5', '1', '5'],
    );
  });

  testWidgets('a marker shows the severity number; the type is spoken', (
    tester,
  ) async {
    final l10n = await _open(tester, textScale: 1.3);
    final semantics = tester.ensureSemantics();
    final map = find.byType(OpsIssuesMap);
    Finder inMap(Finder matching) =>
        find.descendant(of: map, matching: matching);
    expect(inMap(find.text('5')), findsOneWidget);
    expect(inMap(find.text('3')), findsNWidgets(3));
    for (final type in IssueType.values) {
      expect(inMap(find.byIcon(type.icon)), findsNothing);
    }
    final marker = inMap(
      find.bySemanticsLabel(
        '${IssueType.brokenSidewalk.label(l10n)}, '
        '${l10n.severityValue(5)}, ${l10n.urgentBadge}',
      ),
    );
    expect(marker, findsOneWidget);
    expect(tester.getSize(marker), const Size(48, 48));
    // The ring of an urgent issue.
    final circle = tester.widget<Container>(
      find.descendant(of: marker, matching: find.byType(Container)),
    );
    final border = (circle.decoration! as BoxDecoration).border! as Border;
    expect(border.top.width, 4);
    expect(border.top.color, buildLightTheme().extension<AppColors>()!.amber);
    semantics.dispose();
  });

  for (final language in ['he', 'ar', 'en']) {
    testWidgets('$language: the filters are one row that scrolls, with an '
        'arrow where there is more', (tester) async {
      final l10n = await _open(tester, language: language);
      final row = find.byType(SidewaysRow);
      final rtl = language != 'en';
      final chips = find.descendant(
        of: row,
        matching: find.byType(ActionChip, skipOffstage: false),
      );
      expect(chips, findsNWidgets(3));
      expect({
        for (var i = 0; i < 3; i++) tester.getCenter(chips.at(i)).dy,
      }, hasLength(1));
      Finder arrow(IconData icon) =>
          find.descendant(of: row, matching: find.byIcon(icon));
      final center = tester.getCenter(row).dx;
      // At the start: more only at the end, which is the left side in RTL.
      expect(arrow(Icons.chevron_left), findsNothing);
      expect(
        tester.getCenter(arrow(Icons.chevron_right)).dx,
        rtl ? lessThan(center) : greaterThan(center),
      );
      // The arrow does not take the tap or the drag of the row.
      await tester.dragFrom(
        tester.getCenter(arrow(Icons.chevron_right)),
        Offset(rtl ? 600 : -600, 0),
      );
      await tester.pumpAndSettle();
      expect(arrow(Icons.chevron_right), findsNothing);
      expect(
        tester.getCenter(arrow(Icons.chevron_left)).dx,
        rtl ? greaterThan(center) : lessThan(center),
      );
      // The last filter works from here, and "clear" is visible at once.
      final status = tester.getRect(chips.last);
      expect(status.left, greaterThanOrEqualTo(0));
      expect(status.right, lessThanOrEqualTo(360));
      await tester.tap(chips.last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.statusFixed).last);
      await tester.pumpAndSettle();
      expect(find.text(l10n.noMatchingIssues), findsOneWidget);
      expect(arrow(Icons.chevron_left), findsOneWidget, reason: 'same place');

      // With results there is a "clear" button next to the row. The chip that
      // changed is still whole, and the button is inside the screen.
      await tester.tap(chips.last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.statusPlanned).last);
      await tester.pumpAndSettle();
      final clear = tester.getRect(find.byTooltip(l10n.clearFilter));
      expect(clear.left, greaterThanOrEqualTo(0));
      expect(clear.right, lessThanOrEqualTo(360));
      final visible = tester.getRect(row);
      final changed = tester.getRect(chips.last);
      expect(changed.left, greaterThanOrEqualTo(visible.left - 0.5));
      expect(changed.right, lessThanOrEqualTo(visible.right + 0.5));
    });
  }

  testWidgets('a wide screen has room for the filters: no arrows', (
    tester,
  ) async {
    await _open(tester, size: const Size(900, 900));
    for (final icon in [Icons.chevron_left, Icons.chevron_right]) {
      expect(
        find.descendant(
          of: find.byType(SidewaysRow),
          matching: find.byIcon(icon),
        ),
        findsNothing,
      );
    }
  });

  testWidgets('a changed filter shows a button that clears it', (tester) async {
    final l10n = await _open(tester);
    expect(find.byTooltip(l10n.clearFilter), findsNothing);
    await tester.tap(
      find.text(l10n.filterChipLabel(l10n.typeLabel, l10n.filterAll)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(IssueType.pothole.label(l10n)).last);
    await tester.pumpAndSettle();
    expect(find.text(l10n.issuesShown(1)), findsOneWidget);
    await tester.tap(find.byTooltip(l10n.clearFilter));
    await tester.pumpAndSettle();
    expect(find.byTooltip(l10n.clearFilter), findsNothing);
    expect(find.text(l10n.issuesShown(4)), findsOneWidget);
  });

  testWidgets('the bars are the real numbers; no issues, no bar', (
    tester,
  ) async {
    final l10n = await _open(tester, size: const Size(360, 1400));
    await tester.tap(find.text(l10n.tabMetrics));
    await tester.pumpAndSettle();
    final shares = [
      for (final bar in tester.widgetList<FractionallySizedBox>(
        find.byKey(const ValueKey('bar')),
      ))
        bar.widthFactor,
    ];
    // pothole 1, light 0, waste 0, sidewalk 3, other 0.
    expect(shares, [1 / 3, 0, 0, 1, 0]);
  });

  testWidgets('swiping still changes the tab', (tester) async {
    final l10n = await _open(tester, issues: const []);
    // Right-to-left: the next tab comes from the left.
    await tester.fling(find.byType(TabBarView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text(l10n.sectionPlanned), findsOneWidget);
    await tester.fling(find.byType(TabBarView), const Offset(300, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text(l10n.metricUrgent), findsOneWidget);
  });

  // SF-15.
  for (final language in ['he', 'ar', 'en']) {
    testWidgets('the coverage map: small phone, large text, $language', (
      tester,
    ) async {
      final l10n = await _open(
        tester,
        size: _smallest,
        textScale: 1.3,
        language: language,
        coverage: FakeCoverageRepository([
          for (final (geohash, days) in [('sv8wrqf', 1), ('sv8wrqg', 10)])
            CoverageCell(
              geohash: geohash,
              lastScannedAt: DateTime.now().subtract(Duration(days: days)),
            ),
        ]),
      );
      final list = find
          .descendant(
            of: find.byType(ListView).first,
            matching: find.byType(Scrollable),
          )
          .first;
      final toggle = find.byType(SwitchListTile);
      await tester.scrollUntilVisible(toggle, 100, scrollable: list);
      await tester.ensureVisible(toggle);
      await tester.pumpAndSettle();
      expect(tester.getSize(toggle).height, greaterThanOrEqualTo(48));
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      for (final text in [
        l10n.coverageRecent(1),
        l10n.coverageAging(1),
        l10n.coverageOld(0),
        l10n.coverageNever,
      ]) {
        await tester.scrollUntilVisible(find.text(text), 60, scrollable: list);
        _expectWholeWords(tester, find.text(text));
      }
      expect(tester.takeException(), isNull);
    });
  }
}
