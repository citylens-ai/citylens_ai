import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/features/auth/login_screen.dart';
import 'package:citylens_ai/features/auth/remembered_email.dart';
import 'package:citylens_ai/features/report/new_report_screen.dart';
import 'package:citylens_ai/features/session/last_use_store.dart';
import 'package:citylens_ai/features/session/session_controller.dart';
import 'package:citylens_ai/features/session/session_limits.dart';
import 'package:citylens_ai/locale_controller.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fake_report_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';
import 'widget_test.dart' show chooseLanguage, logIn, tapText;

const _day = Duration(days: 1);
const _store = LastUseStore();
const _email = 'resident@test.com';

/// Lets the saved time load and be written.
Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  // The remembered email is read with the real clock, so "now" is real.
  final start = DateTime.now().subtract(_day * 20);
  late DateTime now;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setAppLanguage('he');
    now = start;
  });

  test('the limit is 14 days, in every build without the emulators', () {
    expect(inactivityDays, 14);
    expect(inactivityLimit, _day * 14);
  });

  group('SessionController', () {
    late List<String> calls;
    late Future<void> Function() sendWaiting;
    late SessionController session;

    /// A new app start; [uid] is the account Firebase restored.
    Future<void> open(String? uid) async {
      session = SessionController(
        signOut: () async {
          calls.add('signOut');
          session.onUserChanged(null);
        },
        sendWaiting: () => sendWaiting(),
        onUse: (_) => calls.add('use'),
        clock: () => now,
        sendLimit: const Duration(milliseconds: 20),
      );
      addTearDown(session.dispose);
      expect(session.isBlocked, isTrue, reason: 'nothing before the check');
      session.onUserChanged(uid);
      await _settle();
      await _settle();
    }

    setUp(() {
      calls = [];
      sendWaiting = () async => calls.add('send');
    });

    for (final (days, signedOut) in [(13, false), (14, true), (15, true)]) {
      test('app start after $days days: signed out = $signedOut', () async {
        await _store.save(start);
        now = start.add(_day * days);
        await open('a');
        expect(session.isBlocked, isFalse);
        expect(session.signedOutForInactivity, signedOut);
        expect(calls, signedOut ? ['send', 'signOut'] : ['use']);
        expect(await _store.load(), signedOut ? isNull : _sameTime(now));
      });

      test('return after $days days: signed out = $signedOut', () async {
        await open('a');
        session.onLeave();
        now = start.add(_day * days);
        session.onReturn();
        // At once, not after an await: the next frame must not show the app.
        expect(session.isBlocked, signedOut);
        await _settle();
        expect(session.signedOutForInactivity, signedOut);
        expect(session.isBlocked, isFalse);
      });
    }

    test('one second before 14 days is still signed in', () async {
      await _store.save(start);
      now = start.add(_day * 14 - const Duration(seconds: 1));
      await open('a');
      expect(calls, ['use']);
    });

    test('every use starts the 14 days again', () async {
      await open('a');
      for (var i = 0; i < 5; i++) {
        now = now.add(_day * 13);
        session.onReturn();
      }
      expect(calls, isNot(contains('signOut')));
      expect(await _store.load(), _sameTime(now));
    });

    test('an app that stayed open for 15 days was in use', () async {
      await open('a');
      now = start.add(_day * 15);
      session.onLeave();
      now = now.add(_day);
      session.onReturn();
      expect(calls, isNot(contains('signOut')));
    });

    test('no saved time (an update of the app): counting starts now', () async {
      await open('a');
      expect(calls, ['use']);
      expect(await _store.load(), _sameTime(now));
    });

    test('a clock that was moved back starts the count again', () async {
      await _store.save(start);
      now = start.subtract(_day * 100);
      await open('a');
      expect(calls, ['use']);
      expect(await _store.load(), _sameTime(now));
      now = now.add(_day * 14);
      session.onReturn();
      await _settle();
      expect(session.signedOutForInactivity, isTrue);
    });

    test('a manual sign-out clears the time and gives no reason', () async {
      await open('a');
      session.onUserChanged(null);
      await _settle();
      expect(await _store.load(), isNull);
      expect(session.signedOutForInactivity, isFalse);
      // Nobody is signed in: opening the app is not recorded.
      session
        ..onLeave()
        ..onReturn();
      await _settle();
      expect(await _store.load(), isNull);
    });

    test('another account does not get the old time', () async {
      await open('a');
      now = start.add(_day * 13);
      session.onUserChanged(null);
      session.onUserChanged('b');
      now = now.add(_day * 13);
      session.onReturn();
      await _settle();
      expect(calls, isNot(contains('signOut')));

      // Also when the account changes without a sign-out in between.
      now = now.add(_day * 20);
      session.onUserChanged('c');
      await _settle();
      expect(await _store.load(), _sameTime(now));
      expect(session.isBlocked, isFalse);
    });

    test('an old time without a signed-in user is only deleted', () async {
      await _store.save(start);
      now = start.add(_day * 30);
      await open(null);
      expect(calls, isEmpty);
      expect(session.signedOutForInactivity, isFalse);
      expect(await _store.load(), isNull);
    });

    test('offline: sending gets a time limit, then the sign-out', () async {
      await _store.save(start);
      now = start.add(_day * 14);
      sendWaiting = () => Completer<void>().future; // never completes
      await open('a');
      expect(session.isBlocked, isTrue);
      expect(await _store.load(), _sameTime(start), reason: 'not a new use');
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(calls, ['signOut']);
      expect(session.isBlocked, isFalse);
    });

    test('a failed send does not stop the sign-out', () async {
      await _store.save(start);
      now = start.add(_day * 14);
      sendWaiting = () async => throw StateError('refused');
      await open('a');
      expect(calls, ['signOut']);
    });

    test('leaving during the sign-out is not a new use', () async {
      await _store.save(start);
      now = start.add(_day * 14);
      final sent = Completer<void>();
      sendWaiting = () => sent.future;
      await open('a');
      session
        ..onLeave()
        ..onReturn();
      expect(session.isBlocked, isTrue);
      expect(await _store.load(), _sameTime(start));
      sent.complete();
      await _settle();
      expect(calls, ['signOut'], reason: 'only once');
    });

    test('a failed sign-out keeps the app closed and is tried again', () async {
      await _store.save(start);
      now = start.add(_day * 14);
      var fail = true;
      session = SessionController(
        signOut: () async {
          if (fail) throw StateError('no');
          session.onUserChanged(null);
        },
        clock: () => now,
      );
      addTearDown(session.dispose);
      session.onUserChanged('a');
      await _settle();
      await _settle();
      expect(session.isBlocked, isTrue);
      fail = false;
      session.onReturn();
      await _settle();
      expect(session.isBlocked, isFalse);
      expect(session.signedOutForInactivity, isTrue);
    });
  });

  test('remembered email: 30 days from the last use', () async {
    await rememberEmail(_email, now: start);
    await keepRememberedEmail(now: start.add(_day * 25));
    expect(await loadRememberedEmail(now: start.add(_day * 54)), _email);
    expect(await loadRememberedEmail(now: start.add(_day * 55)), isNull);
  });

  test('remembered email: a use saves nothing when it is off', () async {
    await keepRememberedEmail(now: start);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getKeys().where((key) => key.startsWith('remembered_email')),
      isEmpty,
    );
  });

  group('in the app', () {
    const notice = {
      'he': 'לא השתמשת באפליקציה במשך 14 יום, לכן יש להיכנס שוב.',
      'ar':
          'لم تستخدم التطبيق منذ 14 يومًا، '
          'لذلك يجب تسجيل الدخول مرة أخرى.',
      'en': 'You have not used the app for 14 days, so please log in again.',
    };

    Future<void> pumpApp(
      WidgetTester tester,
      FakeAuthRepository auth, {
      double textScale = 1,
      Future<void> Function()? sendWaiting,
      FakeReportRepository? reports,
    }) async {
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 3;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final issues = FakeIssueRepository();
      await tester.pumpWidget(
        CityLensApp(
          key: UniqueKey(), // a new app start
          authRepository: auth,
          issueRepository: issues,
          photoProcessor: FakePhotoProcessor(),
          reportRepository: reports ?? FakeReportRepository(issues: issues),
          locationService: FakeLocationService(),
          sendWaitingReports: sendWaiting,
          clock: () => now,
        ),
      );
    }

    Future<void> leave(WidgetTester tester) async {
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
    }

    void comeBack(WidgetTester tester) {
      for (final state in [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
    }

    Future<FakeAuthRepository> loggedIn(WidgetTester tester) async {
      final auth = FakeAuthRepository();
      await pumpApp(tester, auth);
      await tester.pumpAndSettle();
      await tapText(tester, 'זכור אותי');
      await logIn(tester, _email);
      expect(find.byType(NewReportScreen), findsOneWidget);
      return auth;
    }

    testWidgets('start after 14 days: the home screen is never built', (
      tester,
    ) async {
      final auth = await loggedIn(tester);
      now = start.add(_day * 14);
      final sent = Completer<void>();
      await pumpApp(tester, auth, sendWaiting: () => sent.future);
      for (var i = 0; i < 10; i++) {
        expect(find.byType(NewReportScreen), findsNothing);
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      sent.complete();
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text(notice['he']!), findsOneWidget);
      expect(find.widgetWithText(TextFormField, _email), findsOneWidget);
    });

    // SF-9: reports that were not sent because the app was closed.
    testWidgets('unsent reports: once per start, only of this account', (
      tester,
    ) async {
      final auth = await loggedIn(tester);
      final reports = FakeReportRepository();
      await pumpApp(tester, auth, reports: reports);
      await tester.pumpAndSettle();
      expect(reports.sendUnsentCalls, [_email]);

      await leave(tester);
      comeBack(tester);
      await tester.pumpAndSettle();
      expect(reports.sendUnsentCalls, hasLength(1));

      await auth.signOut();
      await tester.pumpAndSettle();
      expect(reports.sendUnsentCalls, hasLength(1));
      await logIn(tester, 'crew@test.com');
      expect(reports.sendUnsentCalls, [_email, 'crew@test.com']);
    });

    testWidgets('unsent reports: tried once before an automatic sign-out', (
      tester,
    ) async {
      final auth = await loggedIn(tester);
      now = start.add(_day * 14);
      final reports = FakeReportRepository();
      await pumpApp(tester, auth, reports: reports);
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(reports.sendUnsentCalls, [_email]);
    });

    testWidgets('start after 13 days: the home screen, no message', (
      tester,
    ) async {
      final auth = await loggedIn(tester);
      now = start.add(_day * 13);
      await pumpApp(tester, auth);
      await tester.pumpAndSettle();
      expect(find.byType(NewReportScreen), findsOneWidget);
    });

    testWidgets('return after 14 days: gone in the first frame, also a dialog '
        'or a second screen', (tester) async {
      await loggedIn(tester);
      await tapText(tester, 'הדיווחים שלי');
      await leave(tester);
      now = start.add(_day * 14);
      comeBack(tester);
      await tester.pump(); // the first frame
      expect(find.text('הדיווחים שלי'), findsNothing);
      expect(find.byType(NewReportScreen), findsNothing);
      await tester.pumpAndSettle();
      expect(find.text(notice['he']!), findsOneWidget);
      expect(find.widgetWithText(TextFormField, _email), findsOneWidget);
    });

    testWidgets('return after 13 days keeps the open screen', (tester) async {
      await loggedIn(tester);
      await tapText(tester, 'הדיווחים שלי');
      final before = tester.state(find.byType(Navigator).first);
      await leave(tester);
      now = start.add(_day * 13);
      comeBack(tester);
      await tester.pumpAndSettle();
      expect(find.text('הדיווחים שלי'), findsWidgets);
      expect(tester.state(find.byType(Navigator).first), same(before));
    });

    testWidgets('the message goes away after the next login', (tester) async {
      await loggedIn(tester);
      await leave(tester);
      now = start.add(_day * 15);
      comeBack(tester);
      await tester.pumpAndSettle();
      await logIn(tester, _email);
      expect(find.byType(NewReportScreen), findsOneWidget);
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tapText(tester, 'התנתקות');
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text(notice['he']!), findsNothing);
    });

    testWidgets('the message in three languages, text at 130%', (tester) async {
      final auth = await loggedIn(tester);
      now = start.add(_day * 14);
      await pumpApp(tester, auth, textScale: 1.3);
      await tester.pumpAndSettle();
      expect(find.text(notice['he']!), findsOneWidget);
      await chooseLanguage(tester, 'العربية');
      expect(find.text(notice['ar']!), findsOneWidget);
      await chooseLanguage(tester, 'English');
      expect(find.text(notice['en']!), findsOneWidget);
    });
  });
}

/// Saved times have whole milliseconds.
Matcher _sameTime(DateTime time) => predicate<DateTime?>(
  (saved) => saved?.millisecondsSinceEpoch == time.millisecondsSinceEpoch,
  'the time $time',
);
