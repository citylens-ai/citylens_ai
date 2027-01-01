// The AI check of a repair (SF-24, FR-36): it advises and never blocks.

import 'dart:async';
import 'dart:typed_data';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/close_task/issue_closure.dart';
import 'package:citylens_ai/features/close_task/repair_check.dart';
import 'package:citylens_ai/features/close_task/repair_check_card.dart';
import 'package:citylens_ai/features/close_task/repair_checker.dart';
import 'package:citylens_ai/features/daily_route/task_card.dart';
import 'package:citylens_ai/features/ops_room/issue_card.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/models/photo.dart';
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

const _notFixed = '{"result": "not_fixed", "confidence": 0.82}';
const _fixed = '{"result": "fixed", "confidence": 0.9}';

Issue _issue({String? photoId = 'before'}) => Issue(
  id: 'i',
  type: IssueType.pothole,
  severity: 4,
  status: IssueStatus.received,
  lat: 32.711,
  lng: 35.561,
  geohash: '',
  priorityScore: 0,
  reportersCount: 1,
  createdAt: DateTime(2026, 12, 10),
  descriptionHe: 'TEST',
  descriptionAr: 'TEST',
  photoId: photoId,
);

class _Ai {
  /// The answers in order; then the last one again. An error is thrown.
  List<Object?> answers = [_fixed];
  Completer<void>? hold;
  final List<(Uint8List, Uint8List, IssueType)> asked = [];

  Future<String?> call(
    Uint8List before,
    Uint8List after,
    IssueType type,
  ) async {
    asked.add((before, after, type));
    await hold?.future;
    final answer = answers.length > 1 ? answers.removeAt(0) : answers.single;
    if (answer is String?) return answer;
    throw answer;
  }
}

void main() {
  setUpAll(mockMapCache);
  setUpAll(loadPhoneFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('the answer', () {
    test('fixed, not fixed and not sure', () {
      for (final result in RepairResult.values) {
        final check = parseRepairAnswer(
          '{"result": "${result.code}", "confidence": 0.6}',
        );
        expect(check.result, result);
        expect(check.confidence, 0.6);
      }
    });

    test('below 0.6 it is "not sure"', () {
      for (final code in ['fixed', 'not_fixed']) {
        final check = parseRepairAnswer(
          '{"result": "$code", "confidence": 0.59}',
        );
        expect(check.result, RepairResult.unsure);
      }
    });

    test('an answer in another form is "not sure"', () {
      for (final text in [
        null,
        '',
        'yes',
        '[]',
        '{}',
        '{"result": "fixed"}',
        '{"result": "fixed", "confidence": "high"}',
        '{"result": "fixed", "confidence": 1.2}',
        '{"result": "done", "confidence": 1}',
      ]) {
        final check = parseRepairAnswer(text);
        expect(check.result, RepairResult.unsure, reason: '$text');
        expect(check.confidence, isNull);
      }
    });
  });

  group('the request', () {
    final before = Uint8List.fromList([1]), after = Uint8List.fromList([2]);
    late _Ai ai;
    late RepairChecker checker;
    Future<RepairCheck?> check([Uint8List? photo, Future<Uint8List?>? first]) =>
        checker.check(
          issue: _issue(),
          original: first ?? Future.value(before),
          after: photo ?? after,
        );

    setUp(() {
      ai = _Ai();
      checker = RepairChecker(modelCall: ai.call);
    });

    test('both photos and the type, and nothing else', () async {
      expect((await check())!.result, RepairResult.fixed);
      expect(ai.asked.single, (before, after, IssueType.pothole));
    });

    test('once for each closing, also after a failure', () async {
      ai.answers = [Exception('quota')];
      expect(await check(), isNull);
      expect(await check(), isNull);
      expect(ai.asked, hasLength(1));
    });

    test('two taps while the original photo is loading: one request', () async {
      final photo = Completer<Uint8List?>();
      final answers = [check(after, photo.future), check(after, photo.future)];
      photo.complete(before);
      await Future.wait(answers);
      expect(ai.asked, hasLength(1));
    });

    test('another "after" photo is not checked', () async {
      await check();
      expect(checker.canCheck(_issue(), Uint8List.fromList([3])), isFalse);
      expect(await check(Uint8List.fromList([3])), isNull);
      expect(ai.asked, hasLength(1));
    });

    test('without an original photo nothing is asked; later it may', () async {
      expect(await check(after, Future.value()), isNull);
      expect(await check(after, Future.error(Exception('offline'))), isNull);
      expect(ai.asked, isEmpty);
      expect(checker.canCheck(_issue(photoId: null), after), isFalse);
      expect(await check(), isNotNull);
    });
  });

  group('on the screen', () {
    late _Ai ai;
    late FakeIssueRepository issues;
    late AppLocalizations l10n;

    setUp(() => ai = _Ai());

    Future<void> tap(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(text).last);
    }

    Future<void> start(
      WidgetTester tester, {
      String user = 'crew',
      String language = 'he',
      double textScale = 1,
      Size size = const Size(360, 780),
      ThemeMode mode = ThemeMode.light,
      bool hasOriginal = true,
    }) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = size * 3;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      setAppLanguage(language);
      appAppearance.value = mode;
      addTearDown(() => appAppearance.value = ThemeMode.system);
      l10n = lookupAppLocalizations(Locale(language));
      issues = FakeIssueRepository();
      issues.put(_issue(photoId: hasOriginal ? 'before' : null));
      issues.putPhoto(
        Photo(
          id: 'before',
          issueId: 'i',
          takenBy: 'r',
          kind: PhotoKind.report,
          takenAt: DateTime(2026, 12, 10),
          jpeg: Uint8List.fromList([1]),
        ),
      );
      await tester.pumpWidget(
        CityLensApp(
          authRepository: FakeAuthRepository(),
          issueRepository: issues,
          photoProcessor: FakePhotoProcessor(),
          locationService: FakeLocationService(),
          takeAfterPhoto: (context, {original}) async =>
              Uint8List.fromList([2]),
          repairChecker: RepairChecker(modelCall: ai.call),
        ),
      );
      await tester.pumpAndSettle();
      await logIn(tester, '$user@test.com', loginLabel: l10n.login);
    }

    /// Opens the task, takes the photo and taps "Close task".
    Future<void> close(WidgetTester tester) async {
      await tester.ensureVisible(find.byType(TaskCard).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TaskCard).first);
      await tester.pumpAndSettle();
      await tap(tester, l10n.takeAfterPhoto);
      await tester.pumpAndSettle();
      await tap(tester, l10n.closeTask);
    }

    RepairCheck? saved() => issues.closures['i']?.check;

    testWidgets('"fixed" closes without a question', (tester) async {
      await start(tester);
      await close(tester);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(saved()!.result, RepairResult.fixed);
      expect(saved()!.confidence, 0.9);
      expect(saved()!.reason, isNull);
      // Residents read the issue: it says nothing about the AI.
      expect(
        issues.issues['i']!.verificationResult,
        VerificationResults.notVerified,
      );
    });

    testWidgets('"not fixed": back closes nothing, and the next tap shows the '
        'same answer without a new request', (tester) async {
      ai.answers = [_notFixed];
      await start(tester);
      await close(tester);
      await tester.pumpAndSettle();
      expect(find.text(l10n.repairNotFixedTitle), findsOneWidget);
      await tap(tester, l10n.repairBack);
      await tester.pumpAndSettle();
      expect(issues.closures, isEmpty);
      expect(issues.issues['i']!.status, IssueStatus.received);

      await tap(tester, l10n.closeTask);
      await tester.pumpAndSettle();
      expect(find.text(l10n.repairNotFixedTitle), findsOneWidget);
      expect(ai.asked, hasLength(1));
    });

    testWidgets('closing anyway needs a reason, which is saved', (
      tester,
    ) async {
      ai.answers = [_notFixed];
      await start(tester);
      await close(tester);
      await tester.pumpAndSettle();
      await tap(tester, l10n.repairCloseAnyway);
      await tester.pumpAndSettle();
      expect(issues.closures, isEmpty);

      await tap(tester, l10n.repairReasonTemporary);
      await tester.pumpAndSettle();
      await tap(tester, l10n.repairCloseAnyway);
      await tester.pumpAndSettle();
      expect(saved()!.result, RepairResult.notFixed);
      expect(saved()!.reason, CloseReason.temporary);
      expect(find.text(l10n.taskClosedSent), findsOneWidget);
    });

    testWidgets('no answer in 10 seconds: closes as before', (tester) async {
      ai.hold = Completer();
      await start(tester);
      await close(tester);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.text(l10n.repairChecking), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      await tester.pumpAndSettle();
      expect(issues.closures, hasLength(1));
      expect(saved(), isNull);
      // A late answer changes nothing.
      ai.hold!.complete();
      await tester.pumpAndSettle();
      expect(saved(), isNull);
    });

    testWidgets('an error of the AI: closes as before', (tester) async {
      ai.answers = [Exception('quota')];
      await start(tester);
      await close(tester);
      await tester.pumpAndSettle();
      expect(issues.closures, hasLength(1));
      expect(saved(), isNull);
    });

    testWidgets('no original photo: closes, and the AI is not asked', (
      tester,
    ) async {
      await start(tester, hasOriginal: false);
      await close(tester);
      await tester.pumpAndSettle();
      expect(issues.closures, hasLength(1));
      expect(ai.asked, isEmpty);
    });

    testWidgets('a closing that failed is tried again without the AI', (
      tester,
    ) async {
      await start(tester);
      issues.closeError = StateError('no');
      await close(tester);
      await tester.pumpAndSettle();
      expect(find.text(l10n.closeFailed), findsOneWidget);
      issues.closeError = null;
      // The message covers the button for a while.
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tap(tester, l10n.closeTask);
      await tester.pumpAndSettle();
      expect(saved()!.result, RepairResult.fixed);
      expect(ai.asked, hasLength(1));
    });

    testWidgets('closed by somebody else in the meantime: not closed again', (
      tester,
    ) async {
      ai.hold = Completer();
      await start(tester);
      await close(tester);
      await tester.pump();
      await issues.closeIssue(
        issueId: 'i',
        closedBy: 'other',
        afterPhotoId: 'i-after',
        jpeg: Uint8List(1),
      );
      await tester.pump();
      ai.hold!.complete();
      await tester.pumpAndSettle();
      expect(issues.closures['i']!.closedBy, 'other');
      expect(find.text(l10n.taskAlreadyClosed), findsOneWidget);
    });

    testWidgets('the manager sees the answer and the reason in S-8 and S-5', (
      tester,
    ) async {
      await start(tester, user: 'manager');
      await issues.closeIssue(
        issueId: 'i',
        closedBy: 'crew',
        afterPhotoId: 'i-after',
        jpeg: Uint8List(1),
        check: const RepairCheck(
          result: RepairResult.notFixed,
          confidence: 0.82,
          reason: CloseReason.notVisible,
        ),
      );
      await tester.pumpAndSettle();
      await tap(tester, l10n.tabStatus);
      await tester.pumpAndSettle();
      final card = find.byType(IssueCard);
      await tester.ensureVisible(card.first);
      await tester.pumpAndSettle();
      await tester.tap(card.first);
      await tester.pumpAndSettle();
      final text =
          '${l10n.repairConfidence(l10n.repairResultNotFixed, 82)}\n'
          '${l10n.repairClosedBecause(l10n.repairReasonNotVisible)}';
      expect(find.text(text), findsOneWidget);
      await tap(tester, l10n.taskDetailsTitle);
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
    });

    testWidgets('a closing without an answer says "not verified"; an error '
        'says so', (tester) async {
      for (final error in [null, Exception('offline')]) {
        await start(tester);
        await tester.tap(find.byType(TaskCard).first);
        await tester.pumpAndSettle();
        issues.repairCheckError = error;
        await issues.closeIssue(
          issueId: 'i',
          closedBy: 'other',
          afterPhotoId: 'i-after',
          jpeg: Uint8List(1),
        );
        await tester.pumpAndSettle();
        expect(find.byType(RepairCheckCard), findsOneWidget);
        expect(
          find.text(
            error == null ? l10n.repairNotVerified : l10n.repairLoadError,
          ),
          findsOneWidget,
        );
        await tester.pumpWidget(const SizedBox());
      }
    });

    for (final language in ['he', 'ar', 'en']) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets('small phone, large text, $language, ${mode.name}', (
          tester,
        ) async {
          ai.answers = [_notFixed];
          await start(
            tester,
            language: language,
            mode: mode,
            textScale: 1.3,
            size: const Size(320, 568),
          );
          await close(tester);
          await tester.pumpAndSettle();
          for (final choice
              in find.byType(RadioListTile<CloseReason>).evaluate()) {
            expect(choice.size!.height, greaterThanOrEqualTo(48));
          }
          await tap(tester, l10n.repairReasonOther);
          await tester.pumpAndSettle();
          await tap(tester, l10n.repairCloseAnyway);
          await tester.pumpAndSettle();
          expect(saved()!.reason, CloseReason.other);
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
