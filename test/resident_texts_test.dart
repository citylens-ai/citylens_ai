// "From the resident" on S-5 (SF-5, FR-20): which texts are shown, what is
// read from Firestore, and that the screen works without them.

import 'dart:async';
import 'dart:typed_data';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/data/firestore_issue_repository.dart';
import 'package:citylens_ai/features/close_task/resident_texts.dart';
import 'package:citylens_ai/features/daily_route/task_card.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/widgets/app_buttons.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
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

Issue _issue({
  IssueType type = IssueType.pothole,
  String he = 'בור בכביש',
  String ar = 'حفرة',
  String? en = 'A pothole',
}) => Issue(
  id: 'x',
  type: type,
  severity: 3,
  status: IssueStatus.received,
  lat: 32.71,
  lng: 35.56,
  geohash: '',
  priorityScore: 0,
  reportersCount: 4,
  createdAt: DateTime(2026, 12, 10),
  descriptionHe: he,
  descriptionAr: ar,
  descriptionEn: en,
);

IssueReport _text(String text, int day) =>
    (text: text, sentAt: DateTime(2026, 12, day), photoIds: const []);

Future<(FakeIssueRepository, AppLocalizations)> _openTask(
  WidgetTester tester, {
  Issue? issue,
  required void Function(FakeIssueRepository repo) setUp,
  String language = 'he',
  Size size = const Size(360, 780),
  double textScale = 1,
}) async {
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = size * 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  setAppLanguage(language);
  final repo = FakeIssueRepository()..put(issue ?? _issue());
  setUp(repo);
  await tester.pumpWidget(
    CityLensApp(
      authRepository: FakeAuthRepository(),
      issueRepository: repo,
      photoProcessor: FakePhotoProcessor(),
      locationService: FakeLocationService(),
      takeAfterPhoto: (context, {original}) async => Uint8List.fromList([1]),
    ),
  );
  await tester.pumpAndSettle();
  final l10n = lookupAppLocalizations(Locale(language));
  await logIn(tester, 'crew@test.com', loginLabel: l10n.login);
  // Nothing is read for the list, only for the task that is opened.
  expect(repo.residentTextReads, isEmpty);
  await tester.ensureVisible(find.byType(TaskCard).first);
  await tester.pumpAndSettle();
  await tester.tap(find.byType(TaskCard).first);
  await tester.pumpAndSettle();
  return (repo, l10n);
}

void main() {
  setUpAll(mockMapCache);
  setUpAll(loadPhoneFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => setAppLanguage('he'));

  group('textsForCrew', () {
    test('the newest three, without empty and repeated ones', () {
      expect(
        textsForCrew([
          _text('oldest', 1),
          _text('second', 3),
          _text('  ', 9),
          _text('', 8),
          _text('newest', 7),
          _text(' newest ', 5),
          _text('third', 2),
        ], _issue()),
        ['newest', 'second', 'third'],
      );
    });

    test('the AI text, in any language, says nothing new', () {
      expect(
        textsForCrew([
          _text('בור  בכביש ', 1),
          _text('حفرة', 2),
          _text('A pothole', 3),
          _text('בור בכביש ליד הגן', 4),
        ], _issue()),
        ['בור בכביש ליד הגן'],
      );
    });
  });

  group('getIssueReports', () {
    test('only this issue, at most 20, a broken report is left out', () async {
      final db = FakeFirebaseFirestore();
      Future<void> add(String id, Map<String, Object?> data) =>
          db.collection('reports').doc(id).set({
            'userId': 'secret-uid',
            'issueId': 'x',
            'photoId': 'p',
            'type': 'pothole',
            'description': id,
            'createdAt': Timestamp.fromDate(DateTime(2026, 12, 1)),
            ...data,
          });
      await add('a', {});
      await add('other issue', {'issueId': 'y'});
      await add('broken', {'createdAt': null});
      final repo = FirestoreIssueRepository(db);
      expect(
        [
          for (final r in await repo.getIssueReports('x'))
            (r.text, r.sentAt, r.photoIds.join()),
        ],
        [('a', DateTime(2026, 12, 1), 'p')],
      );

      for (var i = 0; i < 30; i++) {
        await add('many$i', {'issueId': 'z'});
      }
      expect(await repo.getIssueReports('z'), hasLength(maxReportsRead));
    });
  });

  group('S-5', () {
    testWidgets('"other" without an AI text: the resident says what it is', (
      tester,
    ) async {
      final (repo, _) = await _openTask(
        tester,
        issue: _issue(type: IssueType.other, he: '', ar: '', en: null),
        setUp: (repo) => repo.residentTexts = [_text('ספסל שבור בגן', 1)],
      );
      expect(find.text('מהתושב'), findsOneWidget);
      expect(find.text('ספסל שבור בגן'), findsOneWidget);
      expect(find.text(''), findsNothing); // no empty AI line
      expect(repo.residentTextReads, ['x']);

      // A live change of the issue does not read the reports again.
      repo.put(_issue(type: IssueType.other, he: '', ar: '', en: null));
      await tester.pumpAndSettle();
      expect(repo.residentTextReads, ['x']);
    });

    testWidgets('the same text as the AI: no title at all', (tester) async {
      await _openTask(
        tester,
        setUp: (repo) => repo.residentTexts = [_text('בור בכביש', 1)],
      );
      expect(find.text('בור בכביש'), findsWidgets);
      expect(find.text('מהתושב'), findsNothing);
    });

    testWidgets('while loading and after an error S-5 works as before', (
      tester,
    ) async {
      final answer = Completer<void>();
      final (repo, l10n) = await _openTask(
        tester,
        setUp: (repo) => repo
          ..residentTextsWaitFor = answer.future
          ..residentTextsError = StateError('offline'),
      );
      Future<void> expectUsable() async {
        expect(find.text('בור בכביש'), findsWidgets);
        expect(find.text('מהתושב'), findsNothing);
        expect(find.text(l10n.closeTask), findsOneWidget);
        expect(tester.takeException(), isNull);
      }

      await expectUsable();
      answer.complete();
      await tester.pumpAndSettle();
      await expectUsable();

      // And the task can be closed.
      await tester.ensureVisible(find.text(l10n.takeAfterPhoto));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.takeAfterPhoto));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(PrimaryButton));
      await tester.pumpAndSettle();
      expect(repo.issues['x']!.status, IssueStatus.fixed);
    });

    for (final language in ['he', 'ar', 'en']) {
      testWidgets('$language: three long texts fit 320x568 at 130%', (
        tester,
      ) async {
        final (_, l10n) = await _openTask(
          tester,
          language: language,
          size: const Size(320, 568),
          textScale: 1.3,
          setUp: (repo) => repo.residentTexts = [
            for (var i = 1; i <= 4; i++) _text('$i ${'TEST ' * 23}', i),
          ],
        );
        expect(find.text(l10n.fromResidents(3)), findsOneWidget);
        for (var i = 1; i <= 4; i++) {
          expect(
            find.textContaining('$i TEST'),
            i == 1 ? findsNothing : findsOneWidget,
          );
        }
        expect(tester.takeException(), isNull);
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      });
    }
  });
}
