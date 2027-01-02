// "For a period" in the metrics tab of S-8 (SF-27, FR-26, US-9): the choice of
// the dates, the numbers, and the layout in every language.

import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/ops_room/metric_card.dart';
import 'package:citylens_ai/features/ops_room/period_section.dart';
import 'package:citylens_ai/features/task_problems/task_problem_card.dart'
    show problemDayText;
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'period_rig.dart';
import 'screenshots/phone_fonts.dart';

final _l10n = lookupAppLocalizations(const Locale('he'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The value of the card with [label], inside the period section.
String _value(WidgetTester tester, String label) => tester
    .widget<MetricCard>(
      find.descendant(
        of: find.byType(PeriodSection),
        matching: find.ancestor(
          of: find.text(label),
          matching: find.byType(MetricCard),
        ),
      ),
    )
    .value;

Finder _inPicker(Finder finder) =>
    find.descendant(of: find.byType(DatePickerDialog), matching: finder);

/// Cancel, then OK.
final Finder _pickerButton = _inPicker(find.byType(TextButton));

DatePickerDialog _picker(WidgetTester tester) =>
    tester.widget(find.byType(DatePickerDialog));

void _expectDates(WidgetTester tester, DateTime first, DateTime last) {
  final text = first == last
      ? problemDayText(_l10n, first)
      : _l10n.periodDates(
          problemDayText(_l10n, first),
          problemDayText(_l10n, last),
        );
  expect(find.text(text), findsOneWidget);
}

void main() {
  setUpAll(loadPhoneFonts);
  setUpAll(initializeDateFormatting);
  tearDown(() => appAppearance.value = ThemeMode.system);

  testWidgets('the default is the last 30 days', (tester) async {
    await pumpPeriodTab(tester, size: const Size(412, 2600));
    expect(find.text(_l10n.metricsNowTitle), findsOneWidget);
    expect(find.text(_l10n.metricsPeriodTitle), findsOneWidget);
    _expectDates(tester, DateTime(2026, 12, 22), DateTime(2027, 1, 20));
    expect(_value(tester, _l10n.periodOpened), '4');
    expect(_value(tester, _l10n.periodFixed), '2');
    expect(_value(tester, _l10n.periodNoRepair), '1');
    // 4 days and 1 day.
    expect(_value(tester, _l10n.periodResponseDays), '2.5');
    expect(find.text(_l10n.periodMeasured(2)), findsOneWidget);
  });

  testWidgets('7 days and this month change the dates and the numbers', (
    tester,
  ) async {
    await pumpPeriodTab(tester, size: const Size(412, 2600));
    await _tap(tester, find.text(_l10n.periodLast7Days));
    _expectDates(tester, DateTime(2027, 1, 14), DateTime(2027, 1, 20));
    expect(_value(tester, _l10n.periodFixed), '1');
    expect(_value(tester, _l10n.periodResponseDays), '1.0');
    await _tap(tester, find.text(_l10n.periodThisMonth));
    _expectDates(tester, DateTime(2027), DateTime(2027, 1, 20));
    expect(_value(tester, _l10n.periodFixed), '2');
  });

  testWidgets('no data: a message, and no number that looks like a result', (
    tester,
  ) async {
    await pumpPeriodTab(tester, size: const Size(412, 2600), issues: []);
    expect(find.text(_l10n.periodNoData), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(PeriodSection),
        matching: find.byType(MetricCard),
      ),
      findsNothing,
    );
    _expectDates(tester, DateTime(2026, 12, 22), DateTime(2027, 1, 20));
  });

  testWidgets('opened but nothing fixed: "-" with the reason', (tester) async {
    await pumpPeriodTab(
      tester,
      size: const Size(412, 2600),
      issues: [periodIssue('a', DateTime(2027, 1, 10))],
    );
    expect(_value(tester, _l10n.periodResponse), '-');
    expect(find.text(_l10n.periodNothingFixed), findsOneWidget);
  });

  testWidgets('only a closing that waits for the server: "-", another reason', (
    tester,
  ) async {
    await pumpPeriodTab(
      tester,
      size: const Size(412, 2600),
      issues: [
        periodIssue('a', DateTime(2027, 1, 10), status: IssueStatus.fixed),
      ],
    );
    expect(_value(tester, _l10n.periodFixed), '1');
    expect(_value(tester, _l10n.periodResponse), '-');
    expect(find.text(_l10n.periodNotMeasured), findsOneWidget);
  });

  testWidgets('less than a day is in hours; minutes are not "0.0"', (
    tester,
  ) async {
    Issue closedAfter(Duration time) => periodIssue(
      'a',
      DateTime(2027, 1, 10, 8),
      status: IssueStatus.fixed,
      closedAt: DateTime(2027, 1, 10, 8).add(time),
    );
    await pumpPeriodTab(
      tester,
      size: const Size(412, 2600),
      issues: [closedAfter(const Duration(hours: 5, minutes: 30))],
    );
    expect(_value(tester, _l10n.periodResponseHours), '5.5');
    await pumpPeriodTab(
      tester,
      size: const Size(412, 2600),
      issues: [closedAfter(const Duration(minutes: 1))],
    );
    expect(
      _value(tester, _l10n.periodResponseHours),
      _l10n.periodLessThan('0.1'),
    );
  });

  testWidgets('own dates: first and last day, kept after a cancel', (
    tester,
  ) async {
    await pumpPeriodTab(tester, size: const Size(412, 2600));
    await _tap(tester, find.text(_l10n.periodThisMonth));

    // From.
    await _tap(tester, find.text(_l10n.periodOwnDates));
    expect(find.text(_l10n.periodFrom), findsOneWidget);
    expect(_picker(tester).lastDate, DateTime(2027, 1, 20)); // no future dates
    await _tap(tester, _inPicker(find.text('5')));
    await _tap(tester, _pickerButton.last);
    // To: not before the first day.
    expect(find.text(_l10n.periodTo), findsOneWidget);
    expect(_picker(tester).firstDate, DateTime(2027, 1, 5));
    expect(_picker(tester).lastDate, DateTime(2027, 1, 20));
    await _tap(tester, _inPicker(find.text('7')));
    await _tap(tester, _pickerButton.last);
    _expectDates(tester, DateTime(2027, 1, 5), DateTime(2027, 1, 7));
    expect(find.text(_l10n.periodNoData), findsOneWidget);

    // Opened again: a cancel of the first or of the second changes nothing.
    await _tap(tester, find.text(_l10n.periodOwnDates));
    await _tap(tester, _pickerButton.first);
    expect(find.byType(DatePickerDialog), findsNothing);
    _expectDates(tester, DateTime(2027, 1, 5), DateTime(2027, 1, 7));
    await _tap(tester, find.text(_l10n.periodOwnDates));
    await _tap(tester, _inPicker(find.text('12')));
    await _tap(tester, _pickerButton.last);
    await _tap(tester, _pickerButton.first);
    _expectDates(tester, DateTime(2027, 1, 5), DateTime(2027, 1, 7));

    await _tap(tester, find.text(_l10n.periodLast30Days));
    _expectDates(tester, DateTime(2026, 12, 22), DateTime(2027, 1, 20));
  });

  testWidgets('a cancel without own dates keeps the last choice', (
    tester,
  ) async {
    await pumpPeriodTab(tester, size: const Size(412, 2600));
    await _tap(tester, find.text(_l10n.periodOwnDates));
    await _tap(tester, _pickerButton.first);
    final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip));
    expect(
      [for (final chip in chips) chip.selected],
      [false, true, false, false],
    );
  });

  testWidgets('the clock was set back: the picker still opens', (tester) async {
    var now = periodNow;
    await pumpPeriodTab(tester, size: const Size(412, 2600), clock: () => now);
    await _tap(tester, find.text(_l10n.periodOwnDates));
    await _tap(tester, _pickerButton.last);
    await _tap(tester, _pickerButton.last);
    now = DateTime(2026, 12, 10, 12);
    await pumpPeriodTab(tester, size: const Size(412, 2600), clock: () => now);
    await _tap(tester, find.text(_l10n.periodOwnDates));
    expect(tester.takeException(), isNull);
    expect(_picker(tester).lastDate, DateTime(2026, 12, 10));
    await _tap(tester, _pickerButton.last);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the period stays when the manager looks at another tab', (
    tester,
  ) async {
    await pumpPeriodTab(tester, size: const Size(412, 2600));
    await _tap(tester, find.text(_l10n.periodThisMonth));
    final controller = DefaultTabController.of(
      tester.element(find.byType(TabBarView)),
    );
    controller.animateTo(0);
    await tester.pumpAndSettle();
    controller.animateTo(1);
    await tester.pumpAndSettle();
    _expectDates(tester, DateTime(2027), DateTime(2027, 1, 20));
  });

  testWidgets('the app was asleep over midnight: the dates move on', (
    tester,
  ) async {
    var now = periodNow;
    await pumpPeriodTab(tester, size: const Size(412, 2600), clock: () => now);
    now = DateTime(2027, 1, 21, 8);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    _expectDates(tester, DateTime(2026, 12, 23), DateTime(2027, 1, 21));
  });

  for (final language in ['he', 'ar', 'en']) {
    for (final (size, scale) in [
      (const Size(360, 640), 1.0),
      (const Size(360, 640), 1.3),
      (const Size(640, 360), 1.3),
    ]) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets('$language $size x$scale ${mode.name}: nothing is cut', (
          tester,
        ) async {
          appAppearance.value = mode;
          final l10n = lookupAppLocalizations(Locale(language));
          await pumpPeriodTab(
            tester,
            size: size,
            textScale: scale,
            language: language,
            mode: mode,
          );
          final vertical = tester
              .stateList<ScrollableState>(find.byType(Scrollable))
              .firstWhere((s) => s.axisDirection == AxisDirection.down)
              .position;
          for (
            var at = 0.0;
            at < vertical.maxScrollExtent;
            at += size.height / 2
          ) {
            vertical.jumpTo(at);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
          vertical.jumpTo(vertical.maxScrollExtent);
          await tester.pumpAndSettle();
          // All the texts of the section are whole.
          for (final paragraph in tester.renderObjectList<RenderParagraph>(
            find.descendant(
              of: find.byType(PeriodSection),
              matching: find.byType(RichText),
            ),
          )) {
            expect(paragraph.didExceedMaxLines, isFalse);
          }
          await tester.ensureVisible(find.text(l10n.periodLast7Days));
          await tester.pumpAndSettle();
          expect(
            tester.getSize(find.byType(ChoiceChip).first).height,
            greaterThanOrEqualTo(48),
          );
          await tester.ensureVisible(find.text(l10n.periodOwnDates));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.periodOwnDates));
          await tester.pumpAndSettle();
          expect(find.byType(DatePickerDialog), findsOneWidget);
          for (final paragraph in tester.renderObjectList<RenderParagraph>(
            _inPicker(find.byType(RichText)),
          )) {
            expect(
              paragraph.didExceedMaxLines,
              isFalse,
              reason: paragraph.text.toPlainText(),
            );
          }
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
