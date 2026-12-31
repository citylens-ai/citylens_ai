// The new layout of the crew screens S-2 and S-5 (SF-4, SF-5):
// titles that are never cut, the first task under the map, large
// text, touch targets, text sizes and the marks of an urgent task.
//
// The texts are drawn with the fonts of a phone: the default test font is
// much wider, so with it the sizes measured here would mean nothing.

import 'dart:typed_data';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/features/appearance/appearance_button.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/close_task/issue_location_map.dart';
import 'package:citylens_ai/features/close_task/navigate_button.dart';
import 'package:citylens_ai/features/daily_route/route_map.dart';
import 'package:citylens_ai/features/daily_route/stop_badge.dart';
import 'package:citylens_ai/features/daily_route/task_card.dart';
import 'package:citylens_ai/features/ops_room/urgent_badge.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/location/location_service.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/theme.dart';
import 'package:citylens_ai/widgets/app_buttons.dart';
import 'package:citylens_ai/widgets/plain_header.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';
import 'fakes/map_cache.dart';
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show logIn;

const _small = Size(360, 640);
const _smallest = Size(320, 568);
const _statusBar = 24.0;

/// The three-button bar of Android, the tallest one.
const _navigationBar = 48.0;

Issue _issue(int i, {bool urgent = false, int severity = 3}) => Issue(
  id: 'i$i',
  type: IssueType.brokenSidewalk, // the longest name
  severity: severity,
  status: IssueStatus.received,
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

Future<AppLocalizations> _openRoute(
  WidgetTester tester, {
  Size size = _small,
  double textScale = 1,
  String language = 'he',
  bool atDepot = false,
  List<Issue>? issues,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  const bars = FakeViewPadding(top: _statusBar * 3, bottom: _navigationBar * 3);
  tester.view.padding = bars;
  tester.view.viewPadding = bars;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  setAppLanguage(language);
  final repository = FakeIssueRepository();
  (issues ??
          [
            _issue(0, urgent: true, severity: 5),
            for (var i = 1; i < 4; i++) _issue(i),
          ])
      .forEach(repository.put);
  await tester.pumpWidget(
    CityLensApp(
      authRepository: FakeAuthRepository(),
      issueRepository: repository,
      photoProcessor: FakePhotoProcessor(),
      locationService: atDepot
          ? FakeLocationService(failure: LocationFailure.timeout)
          : FakeLocationService(),
      takeAfterPhoto: (context, {original}) async => Uint8List.fromList([1]),
    ),
  );
  await tester.pumpAndSettle();
  final l10n = lookupAppLocalizations(Locale(language));
  await logIn(tester, 'crew@test.com', loginLabel: l10n.login);
  return l10n;
}

Future<void> _openTask(WidgetTester tester) async {
  // The list is lazy, so the card may not exist yet. The drag starts near the
  // bottom, because a drag on the map moves the map.
  if (find.byType(TaskCard).evaluate().isEmpty) {
    final size = tester.view.physicalSize / 3;
    await tester.dragFrom(
      Offset(size.width / 2, size.height - _navigationBar - 30),
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(find.byType(TaskCard).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byType(TaskCard).first);
  await tester.pumpAndSettle();
}

/// The title is drawn whole: every line of it is inside the screen, it has no
/// "…", and it does not touch the buttons.
void _expectWholeTitle(WidgetTester tester, String title) {
  final finder = find.descendant(
    of: find.byType(PlainHeader),
    matching: find.text(title),
  );
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  expect(paragraph.didExceedMaxLines, isFalse);
  expect(paragraph.overflow, isNot(TextOverflow.ellipsis));
  final rect = tester.getRect(finder);
  final width = tester.view.physicalSize.width / 3;
  expect(rect.left, greaterThanOrEqualTo(0));
  expect(rect.right, lessThanOrEqualTo(width));
  // One line only: a title that wraps between the buttons looks broken.
  expect(
    paragraph.getMaxIntrinsicWidth(double.infinity),
    lessThanOrEqualTo(paragraph.size.width + 0.5),
    reason: title,
  );
  for (final button
      in find
          .descendant(
            of: find.byType(PlainHeader),
            matching: find.byWidgetPredicate((w) => w is IconButton),
          )
          .evaluate()) {
    final box = button.renderObject! as RenderBox;
    final other = box.localToGlobal(Offset.zero) & box.size;
    expect(rect.overlaps(other), isFalse, reason: '$title under a button');
  }
}

/// Every text is at least 16 px, before the phone's text size. Only the
/// licence line of OpenStreetMap on the maps is smaller, as on every map.
void _expectTextSizes(WidgetTester tester) {
  for (final element in find.byType(RichText).evaluate()) {
    final text = (element.widget as RichText).text;
    final plain = text.toPlainText();
    if (plain.contains('OpenStreetMap')) continue;
    text.visitChildren((span) {
      final size = span.style?.fontSize;
      if (size != null) expect(size, greaterThanOrEqualTo(16), reason: plain);
      return true;
    });
  }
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
    group(language, () {
      for (final (size, scale, atDepot) in [
        (_small, 1.0, false),
        (_small, 1.0, true),
        (_small, 1.3, false),
        (_small, 1.3, true),
        (_smallest, 1.0, false),
        (_smallest, 1.0, true),
        (_smallest, 1.3, false),
      ]) {
        testWidgets('${size.width.toInt()}x${size.height.toInt()}, text '
            'x$scale${atDepot ? ', depot notice' : ''}: the first task shows '
            'under a larger map', (tester) async {
          final l10n = await _openRoute(
            tester,
            size: size,
            textScale: scale,
            language: language,
            atDepot: atDepot,
          );
          final bottom = size.height - _navigationBar;
          final card = tester.getRect(find.byType(TaskCard).first);
          // The number and the type of the task, not only an edge.
          final number = tester.getRect(
            find.descendant(
              of: find.byType(TaskCard).first,
              matching: find.byType(StopBadge),
            ),
          );
          expect(number.bottom, lessThanOrEqualTo(bottom));
          final map = tester.getRect(find.byType(RouteMap));
          expect(map.bottom, lessThan(card.top));
          if (size == _small && scale == 1 && !atDepot) {
            expect(map.height, greaterThan(220), reason: 'larger than before');
          }
          _expectWholeTitle(tester, l10n.dailyRouteTitle);
          expect(tester.takeException(), isNull);
        });
      }

      testWidgets('320x568 at 130%: S-2 and S-5 to the end', (tester) async {
        final l10n = await _openRoute(
          tester,
          size: _smallest,
          textScale: 1.3,
          language: language,
          atDepot: true,
        );
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        _expectTextSizes(tester);
        await _openTask(tester);
        _expectWholeTitle(tester, l10n.taskDetailsTitle);
        _expectTextSizes(tester);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        final close = find.text(l10n.closeTask);
        await tester.ensureVisible(close);
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        // The reason and the button are on the screen together.
        final reason = tester.getRect(find.text(l10n.closeNeedsAfterPhoto));
        expect(reason.top, greaterThan(_statusBar));
        expect(reason.bottom, lessThan(tester.getRect(close).top));
        expect(tester.takeException(), isNull);
      });
    });
  }

  testWidgets('an urgent task has a terracotta border, the others do not', (
    tester,
  ) async {
    await _openRoute(tester, size: const Size(411, 1400));
    final cards = [
      for (final element in find.byType(TaskCard).evaluate())
        (
          (element.widget as TaskCard).issue.isUrgent,
          (tester
                      .widget<Card>(
                        find.descendant(
                          of: find.byWidget(element.widget),
                          matching: find.byType(Card),
                        ),
                      )
                      .shape!
                  as RoundedRectangleBorder)
              .side,
        ),
    ];
    final colors = tester.element(find.byType(TaskCard).first).appColors;
    expect(cards.where((c) => c.$1), hasLength(1));
    for (final (isUrgent, side) in cards) {
      expect(side.color, isUrgent ? colors.urgentAccent : colors.cardBorder);
    }
  });

  testWidgets('a stop has the same number and color on the map and in the '
      'list', (tester) async {
    await _openRoute(tester, size: const Size(411, 1400));
    List<(int, int, bool)> badges(Type parent) => [
      for (final badge in tester.widgetList<StopBadge>(
        find.descendant(
          of: find.byType(parent),
          matching: find.byType(StopBadge),
        ),
      ))
        (badge.number, badge.severity, badge.isUrgent),
    ];
    expect(badges(TaskCard), hasLength(4));
    expect(badges(RouteMap), badges(TaskCard));
  });

  testWidgets('S-5: the order of the cards, and no reason after the photo', (
    tester,
  ) async {
    final l10n = await _openRoute(tester);
    await _openTask(tester);
    expect(find.byType(UrgentBadge), findsOneWidget);
    double top(Finder finder) => tester.getRect(finder).top;
    final order = [
      top(find.byType(UrgentBadge)),
      top(find.text(l10n.originalPhoto)),
      top(find.byType(IssueLocationMap)),
      top(find.byType(NavigateButton)),
      top(find.text(l10n.closingTitle)),
      top(find.text(l10n.takeAfterPhoto)),
      top(find.text(l10n.closeNeedsAfterPhoto)),
      top(find.text(l10n.closeTask)),
    ];
    expect(order, [...order]..sort());

    await tester.ensureVisible(find.text(l10n.takeAfterPhoto));
    await tester.pumpAndSettle();
    await tester.tap(find.text(l10n.takeAfterPhoto));
    await tester.pumpAndSettle();
    expect(find.text(l10n.closeNeedsAfterPhoto), findsNothing);
    expect(
      tester.widget<PrimaryButton>(find.byType(PrimaryButton)).onPressed,
      isNotNull,
    );
  });

  testWidgets('S-5 has no side menu, so light / dark is in its header', (
    tester,
  ) async {
    await _openRoute(tester);
    await _openTask(tester);
    await tester.tap(find.byType(AppearanceButton));
    await tester.pumpAndSettle();
    expect(appAppearance.value, ThemeMode.dark);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(TaskCard), findsWidgets);
    expect(find.byType(AppearanceButton), findsNothing);
  });
}
