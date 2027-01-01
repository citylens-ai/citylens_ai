// SF-23 (FR-8): a message inside the app when the crew planned or fixed an
// issue that this resident reported or marked "I see it too".

import 'dart:io';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/status_news/seen_status_store.dart';
import 'package:citylens_ai/features/status_news/status_news.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fakes/fake_seen_repository.dart';
import 'fakes/map_cache.dart';
import 'my_reports_test.dart' show addReport, issue, me;
import 'new_report_test.dart' show ReportRig;
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show logIn;

const _received = IssueStatus.received;
const _planned = IssueStatus.planned;
const _fixed = IssueStatus.fixed;

void main() {
  late Directory dir;
  late ReportRig rig;
  late FakeSeenRepository seen;
  const store = SeenStatusStore();
  setUpAll(mockMapCache);
  setUpAll(loadPhoneFonts);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    appAppearance.value = ThemeMode.light;
    dir = Directory.systemTemp.createTempSync('citylens_news');
    rig = ReportRig(dir);
    seen = FakeSeenRepository(rig.reports.issues);
  });
  tearDown(() {
    appAppearance.value = ThemeMode.system;
    setAppLanguage('he');
    dir.deleteSync(recursive: true);
  });

  void setStatus(String id, IssueStatus status) =>
      rig.reports.issues.put(issue('issue-$id', status: status));

  group('what is news', () {
    late StatusNews news;
    Future<void> settle() => Future<void>.delayed(
      StatusNews.settleTime + const Duration(milliseconds: 100),
    );
    List<String> ids() => [for (final issue in news.changes) issue.id];
    setUp(
      () => news = StatusNews(
        issues: rig.reports.issues,
        reports: rig.reports,
        seenRepository: seen,
      ),
    );
    tearDown(() => news.dispose());

    test('the first use after the update says nothing', () async {
      addReport(rig, '1', status: _planned);
      addReport(rig, '2', status: _fixed);
      await news.start(me);
      await settle();
      expect(news.changes, isEmpty);
      expect(await store.load(me), {'issue-1': _planned, 'issue-2': _fixed});
    });

    test('changes from while the app was closed: together, once', () async {
      await store.save(me, {
        'issue-1': _received,
        'issue-2': _planned,
        'issue-3': _fixed,
        'issue-4': _planned,
      });
      addReport(rig, '1', status: _planned);
      addReport(rig, '2', status: _fixed);
      addReport(rig, '3', status: _fixed);
      addReport(rig, '4'); // taken back: nothing to say
      var messages = 0;
      news.addListener(() => messages++);
      await news.start(me);
      await settle();
      expect(ids(), unorderedEquals(['issue-1', 'issue-2']));
      expect(messages, 1);

      // Closed before it was shown: again at the next start.
      expect((await store.load(me))!['issue-1'], _received);
      news.markShown();
      await Future<void>.delayed(Duration.zero);
      final next = StatusNews(
        issues: rig.reports.issues,
        reports: rig.reports,
        seenRepository: seen,
      );
      addTearDown(next.dispose);
      await next.start(me);
      await settle();
      expect(next.changes, isEmpty);
    });

    test('live, for a report and for "me too", not for others', () async {
      addReport(rig, '1');
      addReport(rig, '2', userId: 'someone@else.com');
      setStatus('3', _received);
      seen.add(me, 'issue-3', DateTime(2026, 12, 20));
      await news.start(me);
      await settle();
      for (final id in ['1', '2', '3']) {
        setStatus(id, _planned);
      }
      await settle();
      expect(ids(), unorderedEquals(['issue-1', 'issue-3']));
      news.markShown();
      news.dismiss();
      setStatus('1', _fixed);
      await settle();
      expect(ids(), ['issue-1']);
    });

    test('another field of the issue is not news', () async {
      addReport(rig, '1');
      await news.start(me);
      await settle();
      rig.reports.issues.countOneMore('issue-1');
      await settle();
      expect(news.changes, isEmpty);
    });

    test('a report that is still on the phone is not watched', () async {
      addReport(rig, '1', waitingToSend: true, status: _planned);
      await news.start(me);
      await settle();
      expect(await store.load(me), isNull);
    });

    test('signing out deletes it, and another account starts clean', () async {
      addReport(rig, '1');
      await news.start(me);
      await settle();
      setStatus('1', _planned);
      await settle();
      expect(news.changes, hasLength(1));
      news.stop();
      expect(news.changes, isEmpty);
      await Future<void>.delayed(Duration.zero);
      expect(await store.load(me), isNull);

      await store.save(me, {'issue-1': _received});
      await news.start('someone@else.com');
      await settle();
      expect(await store.load(me), isNull);
    });

    test('a broken list on the phone is like a first use', () async {
      SharedPreferences.setMockInitialValues({'seen_status_$me': '{x'});
      addReport(rig, '1', status: _fixed);
      await news.start(me);
      await settle();
      expect(news.changes, isEmpty);
    });
  });

  group('the message', () {
    late AppLocalizations l10n;
    Future<void> open(
      WidgetTester tester, {
      Size size = const Size(360, 780),
      double textScale = 1,
      String language = 'he',
      String email = me,
    }) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = size * 3;
      tester.view.padding = const FakeViewPadding(top: 72, bottom: 144);
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      setAppLanguage(language);
      l10n = lookupAppLocalizations(Locale(language));
      await tester.pumpWidget(
        CityLensApp(
          authRepository: FakeAuthRepository(),
          issueRepository: rig.reports.issues,
          photoProcessor: rig.processor,
          locationService: rig.location,
          classificationService: rig.classifier,
          reportRepository: rig.reports,
          takeReportPhoto: rig.takePhoto,
          seenRepository: seen,
        ),
      );
      await tester.pumpAndSettle();
      await logIn(tester, email, loginLabel: l10n.login);
    }

    Future<void> wait(WidgetTester tester) async {
      await tester.pump(StatusNews.settleTime);
      await tester.pumpAndSettle();
    }

    String plannedText() =>
        l10n.statusNewsOne(l10n.typePothole, l10n.statusPlanned);

    testWidgets('opens the report, first and marked', (tester) async {
      addReport(rig, '1', daysAgo: 9);
      addReport(rig, '2', type: IssueType.waste);
      await open(tester);
      expect(find.byIcon(Icons.close), findsNothing);
      setStatus('1', _planned);
      await wait(tester);
      expect(find.text(plannedText()), findsOneWidget);
      await tester.tap(find.text(l10n.statusNewsOpen(1)));
      await tester.pumpAndSettle();
      expect(find.text(plannedText()), findsNothing);
      expect(find.text(l10n.myReportsTitle), findsOneWidget);
      expect(
        tester.getTopLeft(find.text(l10n.typePothole)).dy,
        lessThan(tester.getTopLeft(find.text(l10n.typeWaste)).dy),
      );
      // Back goes to the home screen.
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(l10n.newReportTitle), findsOneWidget);
    });

    testWidgets('several changes are one message; closing it ends it', (
      tester,
    ) async {
      addReport(rig, '1');
      addReport(rig, '2');
      await open(tester);
      setStatus('1', _planned);
      setStatus('2', _fixed);
      await wait(tester);
      expect(find.text(l10n.statusNewsMany(2)), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(find.text(l10n.statusNewsMany(2)), findsNothing);
      expect(await store.load(me), {'issue-1': _planned, 'issue-2': _fixed});
    });

    testWidgets('not over a dialog, a camera screen or another app: it waits', (
      tester,
    ) async {
      addReport(rig, '1');
      await open(tester);
      final context = tester.element(find.byType(Scaffold).first);
      showDialog<void>(context: context, builder: (_) => const SizedBox());
      await tester.pumpAndSettle();
      setStatus('1', _planned);
      await wait(tester);
      expect(find.text(plannedText()), findsNothing);
      // Not shown, so not "told" either.
      expect((await store.load(me))!['issue-1'], _received);
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
      expect(find.text(plannedText()), findsOneWidget);
      expect((await store.load(me))!['issue-1'], _planned);

      // It is also hidden by a dialog, a sheet or a camera that opens later.
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => const Scaffold()));
      await tester.pumpAndSettle();
      expect(find.text(plannedText()), findsNothing);
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
      expect(find.text(plannedText()), findsOneWidget);

      // The camera of the phone is another app.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pumpAndSettle();
      expect(find.text(plannedText()), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text(plannedText()), findsOneWidget);
    });

    testWidgets('not while a report is being corrected', (tester) async {
      addReport(rig, '1');
      addReport(rig, '2');
      await open(tester);
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushNamed('/new-report', arguments: rig.reports.reports['2']!);
      await tester.pumpAndSettle();
      setStatus('1', _planned);
      await wait(tester);
      expect(find.text(plannedText()), findsNothing);
    });

    testWidgets('only for residents', (tester) async {
      addReport(rig, '1', userId: 'crew@test.com');
      await open(tester, email: 'crew@test.com');
      setStatus('1', _planned);
      await wait(tester);
      expect(find.text(plannedText()), findsNothing);
      expect(await store.load('crew@test.com'), isNull);
    });

    for (final language in ['he', 'ar', 'en']) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets('layout $language, ${mode.name}', (tester) async {
          appAppearance.value = mode;
          addReport(rig, '1', type: IssueType.brokenSidewalk);
          await open(
            tester,
            size: const Size(320, 568),
            textScale: 1.3,
            language: language,
          );
          rig.reports.issues.put(
            issue('issue-1', type: IssueType.brokenSidewalk, status: _planned),
          );
          await wait(tester);
          expect(find.text(l10n.statusNewsOpen(1)), findsOneWidget);
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(
            tester,
            meetsGuideline(
              CustomMinimumContrastGuideline(
                finder: find.text(
                  l10n.statusNewsOne(
                    l10n.typeBrokenSidewalk,
                    l10n.statusPlanned,
                  ),
                ),
                description: 'message about a status',
              ),
            ),
          );
        });
      }
    }
  });
}
