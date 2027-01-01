// SF-22: the village map (S-9), "I see it too" and the photos before and after
// (FR-33, FR-34, FR-48). The rules: tool/emulator/check_village_map_rules.dart.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/data/firestore_issue_repository.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/ops_room/issue_card.dart';
import 'package:citylens_ai/features/ops_room/ops_issues_map.dart';
import 'package:citylens_ai/features/ops_room/recent_days.dart';
import 'package:citylens_ai/features/ops_room/urgent_badge.dart';
import 'package:citylens_ai/features/report/firestore_report_repository.dart';
import 'package:citylens_ai/features/report/report.dart';
import 'package:citylens_ai/features/report/report_repository.dart';
import 'package:citylens_ai/features/village_map/before_after.dart';
import 'package:citylens_ai/features/village_map/firestore_seen_repository.dart';
import 'package:citylens_ai/features/village_map/seen_repository.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/models/photo.dart';
import 'package:citylens_ai/widgets/app_buttons.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fakes/fake_seen_repository.dart';
import 'fakes/map_cache.dart';
import 'new_report_test.dart' show ReportRig;
import 'screenshots/phone_fonts.dart';
import 'widget_test.dart' show logIn;

const _me = 'resident@test.com';

final Uint8List _jpeg = img.encodeJpg(img.Image(width: 40, height: 30));

Issue _issue(
  String id, {
  IssueType type = IssueType.pothole,
  IssueStatus status = IssueStatus.received,
  int severity = 3,
  int place = 0,
  int fixedDaysAgo = 0,
  bool isUrgent = false,
}) {
  final now = DateTime.now();
  return Issue(
    id: id,
    type: type,
    severity: severity,
    status: status,
    lat: 32.71 + place * 0.002,
    lng: 35.56 + place * 0.001,
    geohash: 'svc614wj8',
    priorityScore: 32,
    reportersCount: 2,
    createdAt: DateTime(now.year, now.month, now.day - 9),
    descriptionHe: 'RESIDENT TEXT',
    descriptionAr: 'RESIDENT TEXT',
    photoId: '$id-main',
    isUrgent: isUrgent,
    closedAt: status == IssueStatus.fixed
        ? DateTime(now.year, now.month, now.day - fixedDaysAgo)
        : null,
  );
}

void _putPhotos(ReportRig rig, String issueId) {
  for (final (id, kind) in [
    ('$issueId-main', PhotoKind.report),
    ('$issueId-after', PhotoKind.after),
  ]) {
    rig.reports.issues.putPhoto(
      Photo(
        id: id,
        issueId: issueId,
        takenBy: 'SOMEBODY',
        kind: kind,
        takenAt: DateTime(2026, 12, 20),
        jpeg: _jpeg,
      ),
    );
  }
}

void main() {
  group('"I see it too" is saved once', () {
    late FakeFirebaseFirestore db;
    late FirestoreReportRepository reports;
    late FirestoreSeenRepository seen;
    setUp(() {
      db = FakeFirebaseFirestore();
      reports = FirestoreReportRepository(db);
      seen = FirestoreSeenRepository(
        db,
        const Duration(seconds: 10),
        () => DateTime(2027, 1, 1, 0, 30),
      );
    });

    Future<(SubmitResult, String)> report(
      String user, {
      IssueType? type,
    }) async {
      final ids = reports.newIds();
      final result = await reports.submit(
        NewReport(
          ids: ids,
          userId: user,
          type: type ?? IssueType.pothole,
          severity: 3,
          lat: 32.71,
          lng: 35.56,
          description: '',
          descriptionHe: '',
          descriptionAr: '',
          classificationPending: false,
          jpeg: Uint8List(3),
        ),
      );
      return (result, ids.issueId);
    }

    Future<Map<String, dynamic>?> read(String path) async =>
        (await db.doc(path).get()).data();
    Future<int> count(String id) async =>
        (await read('issues/$id'))!['reportersCount'] as int;

    test('+ 1, the record without a time, and the day in my list', () async {
      final (_, id) = await report('a');
      final before = (await read('issues/$id'))!;
      expect(
        await seen.markSeen(issueId: id, userId: 'b'),
        SeenOutcome.counted,
      );
      expect(await read('issues/$id'), {...before, 'reportersCount': 2});
      expect(await read('issues/$id/reporters/b'), {'seen': true});
      // The day on the phone, as midnight UTC.
      expect(await read('users/b/seenIssues/$id'), {
        'day': Timestamp.fromDate(DateTime.utc(2027)),
      });
      final mine = (await seen.watchSeen('b').first).single;
      expect((mine.issueId, mine.day), (id, DateTime(2027)));
      expect(await seen.watchSeen('a').first, isEmpty);
    });

    test('again, or after a report: nothing changes', () async {
      final (_, id) = await report('a');
      await report('c'); // joined: 2
      await seen.markSeen(issueId: id, userId: 'b');
      for (final user in ['a', 'b', 'c']) {
        expect(
          await seen.markSeen(issueId: id, userId: user),
          SeenOutcome.alreadyCounted,
        );
      }
      expect(await count(id), 3);
      expect(await read('users/a/seenIssues/$id'), isNull);
    });

    test('a Sprint 01 report has no record, and still counts', () async {
      final (_, id) = await report('a');
      await db.doc('issues/$id/reporters/a').delete();
      expect(
        await seen.markSeen(issueId: id, userId: 'a'),
        SeenOutcome.alreadyCounted,
      );
      expect(await count(id), 1);
    });

    test('a report after the button is not counted again', () async {
      final (_, id) = await report('a');
      await seen.markSeen(issueId: id, userId: 'b');
      final (result, _) = await report('b');
      expect(result.outcome, SubmitOutcome.alreadyReported);
      expect(await count(id), 2);
      expect((await reports.watchMyReports('b').first).single.issueId, id);
    });

    test('fixed or removed in the meantime: nothing is saved', () async {
      final (_, id) = await report('a');
      await db.doc('issues/$id').update({'status': 'fixed'});
      for (final issue in [id, 'gone']) {
        expect(
          await seen.markSeen(issueId: issue, userId: 'b'),
          SeenOutcome.closed,
        );
      }
      expect(await count(id), 1);
      expect(await read('users/b/seenIssues/$id'), isNull);
    });

    test('a refusal by the rules is an error, after three attempts', () async {
      final refusing = _Refusing();
      await refusing.doc('issues/x').set({
        'status': 'received',
        'reportersCount': 1,
      });
      await expectLater(
        FirestoreSeenRepository(refusing).markSeen(issueId: 'x', userId: 'b'),
        throwsA(isA<FirebaseException>()),
      );
      expect(refusing.attempts, FirestoreSeenRepository.maxAttempts);
    });

    test('only issues fixed in the last 7 days', () async {
      final (_, id) = await report('a');
      final start = startOfRecentDays(DateTime(2027, 1, 10, 15));
      expect(start, DateTime(2027, 1, 4));
      final issues = FirestoreIssueRepository(db);
      for (final (closedAt, shown) in [
        (DateTime(2027, 1, 4), 1),
        (DateTime(2027, 1, 3, 23, 59), 0),
      ]) {
        await db.doc('issues/$id').update({
          'status': 'fixed',
          'closedAt': Timestamp.fromDate(closedAt),
        });
        expect(await issues.watchFixedSince(start).first, hasLength(shown));
      }
    });
  });

  group('S-9', () {
    late Directory dir;
    late ReportRig rig;
    late FakeSeenRepository seen;
    late AppLocalizations l10n;
    setUpAll(mockMapCache);
    setUpAll(loadPhoneFonts);
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      appAppearance.value = ThemeMode.light;
      dir = Directory.systemTemp.createTempSync('citylens_village');
      rig = ReportRig(dir);
      seen = FakeSeenRepository(rig.reports.issues);
    });
    tearDown(() {
      appAppearance.value = ThemeMode.system;
      setAppLanguage('he');
      dir.deleteSync(recursive: true);
    });

    Future<void> tapText(WidgetTester tester, String text) async {
      await tester.ensureVisible(find.text(text).last);
      await tester.pumpAndSettle();
      await tester.tap(find.text(text).last);
      await tester.pumpAndSettle();
    }

    Future<void> openMenu(WidgetTester tester, String item) async {
      await tester.tap(find.byIcon(Icons.menu));
      await tester.pumpAndSettle();
      await tapText(tester, item);
    }

    Future<void> open(
      WidgetTester tester, {
      Size size = const Size(360, 780),
      double textScale = 1,
      String language = 'he',
    }) async {
      tester.view.devicePixelRatio = 3;
      tester.view.physicalSize = size * 3;
      const bars = FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
      tester.view.padding = bars;
      tester.view.viewPadding = bars;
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
      await logIn(tester, _me, loginLabel: l10n.login);
      await openMenu(tester, l10n.villageMapTitle);
    }

    Future<void> openCard(WidgetTester tester, String id) async {
      final card = find.byWidgetPredicate(
        (widget) => widget is IssueCard && widget.issue.id == id,
      );
      // At the edge: a finger on the map moves the map, not the list.
      for (var i = 0; i < 20 && card.evaluate().isEmpty; i++) {
        await tester.dragFrom(const Offset(6, 300), const Offset(0, -120));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
    }

    void put(Issue issue) => rig.reports.issues.put(issue);
    Finder inSheet(Finder finder) =>
        find.descendant(of: find.byType(BottomSheet), matching: finder);

    testWidgets('open and recently fixed issues, never old or private data', (
      tester,
    ) async {
      put(_issue('open', isUrgent: true));
      put(_issue('planned', status: IssueStatus.planned, place: 1));
      put(_issue('new', status: IssueStatus.fixed, fixedDaysAgo: 6, place: 2));
      put(_issue('old', status: IssueStatus.fixed, fixedDaysAgo: 7, place: 3));
      await open(tester);
      final shown = tester
          .widget<OpsIssuesMap>(find.byType(OpsIssuesMap))
          .issues
          .map((issue) => issue.id);
      expect(shown, unorderedEquals(['open', 'planned', 'new']));
      expect(find.byType(VillageMarker), findsNWidgets(3));
      expect(find.byType(PlannedSign), findsOneWidget);

      await openCard(tester, 'open');
      for (final text in [
        l10n.severityValue(3),
        l10n.statusReceived,
        l10n.reportersCount(2),
        l10n.openedDaysAgo(9),
      ]) {
        expect(inSheet(find.text(text)), findsOneWidget, reason: text);
      }
      expect(find.byType(UrgentBadge), findsNothing);
      expect(find.textContaining('RESIDENT TEXT'), findsNothing);
      expect(rig.reports.issues.photoReads, isEmpty);
    });

    testWidgets('a tap on a marker opens the same card', (tester) async {
      put(_issue('open', type: IssueType.waste));
      await open(tester);
      await tester.tap(find.byType(VillageMarker));
      await tester.pumpAndSettle();
      expect(inSheet(find.text(l10n.seeItToo)), findsOneWidget);
    });

    testWidgets('"I see it too": counted once, then in my reports', (
      tester,
    ) async {
      put(_issue('open'));
      await open(tester);
      await openCard(tester, 'open');
      final answer = Completer<void>();
      seen.waitsFor = answer.future;
      await tester.tap(find.text(l10n.seeItToo));
      await tester.pump();
      // Nothing is promised before the server answers.
      expect(find.text(l10n.seenCounted), findsNothing);
      expect(
        tester
            .widget<PrimaryButton>(inSheet(find.byType(PrimaryButton)))
            .isLoading,
        isTrue,
      );
      await tester.tap(inSheet(find.byType(PrimaryButton)));
      answer.complete();
      await tester.pumpAndSettle();
      expect(seen.calls, 1);
      expect(find.text(l10n.seenCounted), findsOneWidget);
      expect(inSheet(find.text(l10n.reportersCount(3))), findsOneWidget);
      expect(find.text(l10n.seeItToo), findsNothing);

      // Opened again: already reported.
      await tester.tapAt(const Offset(20, 60));
      await tester.pumpAndSettle();
      await openCard(tester, 'open');
      expect(inSheet(find.text(l10n.alreadyReported)), findsOneWidget);
      await tester.tapAt(const Offset(20, 60));
      await tester.pumpAndSettle();

      await openMenu(tester, l10n.myReportsTitle);
      expect(find.text(l10n.meTooLabel), findsOneWidget);
      expect(find.text(l10n.statusReceived), findsOneWidget);
      expect(find.text(l10n.editAction), findsNothing);
      put(_issue('open', status: IssueStatus.planned));
      await tester.pumpAndSettle();
      expect(find.text(l10n.statusPlanned), findsOneWidget);
    });

    testWidgets('my own report: no button', (tester) async {
      put(_issue('open'));
      rig.reports.putReport(
        Report(
          id: 'r',
          userId: _me,
          issueId: 'open',
          photoId: 'p',
          type: IssueType.pothole,
          description: '',
          createdAt: DateTime(2026, 12, 20),
        ),
      );
      seen.add(_me, 'open', DateTime(2026, 12, 20));
      await open(tester);
      await openCard(tester, 'open');
      expect(inSheet(find.text(l10n.alreadyReported)), findsOneWidget);
      expect(find.text(l10n.seeItToo), findsNothing);
      await tester.tapAt(const Offset(20, 60));
      await tester.pumpAndSettle();
      // One card in S-7, the report.
      await openMenu(tester, l10n.myReportsTitle);
      expect(find.text(l10n.typePothole), findsOneWidget);
      expect(find.text(l10n.meTooLabel), findsNothing);
    });

    testWidgets('refused or offline: it says so, and can be tried again', (
      tester,
    ) async {
      put(_issue('open'));
      seen.error = FirebaseException(
        plugin: 'cloud_firestore',
        code: 'permission-denied',
      );
      await open(tester);
      await openCard(tester, 'open');
      await tapText(tester, l10n.seeItToo);
      expect(find.text(l10n.seenNotConfirmed), findsOneWidget);
      expect(find.text(l10n.seenCounted), findsNothing);
      seen.error = null;
      await tapText(tester, l10n.seeItToo);
      expect(find.text(l10n.seenCounted), findsOneWidget);
      expect(find.text(l10n.seenNotConfirmed), findsNothing);
    });

    testWidgets('fixed in the meantime: not counted, and it says so', (
      tester,
    ) async {
      put(_issue('open'));
      _putPhotos(rig, 'open');
      seen.answer = SeenOutcome.closed;
      await open(tester);
      await openCard(tester, 'open');
      await tapText(tester, l10n.seeItToo);
      expect(find.text(l10n.seenClosed), findsOneWidget);
      put(_issue('open', status: IssueStatus.fixed));
      await tester.pumpAndSettle();
      expect(find.text(l10n.seenClosed), findsOneWidget);
      expect(find.byType(BeforeAfter), findsOneWidget);
    });

    testWidgets('lists that cannot be read do not hide the map or S-7', (
      tester,
    ) async {
      put(_issue('open'));
      seen.watchError = StateError('x');
      rig.reports.issues.fixedError = StateError('x');
      await open(tester);
      await openCard(tester, 'open');
      expect(inSheet(find.text(l10n.seeItToo)), findsOneWidget);
      await tester.tapAt(const Offset(20, 60));
      await tester.pumpAndSettle();
      await openMenu(tester, l10n.myReportsTitle);
      expect(find.text(l10n.noReportsYet), findsOneWidget);
    });

    testWidgets('no open issues: a message, and a new report', (tester) async {
      await open(tester);
      expect(find.text(l10n.noOpenIssues), findsOneWidget);
      expect(find.byType(OpsIssuesMap), findsNothing);
      await tapText(tester, l10n.newReportTitle);
      expect(find.text(l10n.villageMapTitle), findsNothing);
    });

    testWidgets('no connection: a message', (tester) async {
      rig.reports.issues.watchError = StateError('x');
      await open(tester);
      expect(find.text(l10n.issuesLoadError), findsOneWidget);
    });

    testWidgets('before and after: two photos and a slider', (tester) async {
      put(_issue('done', status: IssueStatus.fixed, fixedDaysAgo: 1));
      _putPhotos(rig, 'done');
      await open(tester);
      await openCard(tester, 'done');
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(rig.reports.issues.photoReads, ['done-main', 'done-after']);
      expect(inSheet(find.text(l10n.fixedDaysAgo(1))), findsOneWidget);
      expect(find.text(l10n.seeItToo), findsNothing);
      expect(find.textContaining('SOMEBODY'), findsNothing);
      expect(find.text(l10n.beforeLabel), findsOneWidget);
      expect(find.text(l10n.afterLabel), findsOneWidget);

      // The "before" part begins on the right, like the slider.
      final clip = find.descendant(
        of: find.byType(BeforeAfter),
        matching: find.byWidgetPredicate(
          (widget) => widget is ClipRect && widget.clipper != null,
        ),
      );
      Rect part() =>
          tester.widget<ClipRect>(clip).clipper!.getClip(tester.getSize(clip));
      final width = tester.getSize(clip).width;
      expect(part().right, width);
      expect(part().width, closeTo(width / 2, 1));
      await tester.drag(find.byType(Slider), const Offset(-400, 0));
      await tester.pumpAndSettle();
      expect(part().width, width);
      expect(find.text(l10n.afterLabel), findsNothing);
    });

    testWidgets('photos refused or missing: a message, and try again', (
      tester,
    ) async {
      put(_issue('done', status: IssueStatus.fixed));
      rig.reports.issues.photoError = StateError('denied');
      await open(tester);
      await openCard(tester, 'done');
      expect(find.text(l10n.beforeAfterUnavailable), findsOneWidget);
      rig.reports.issues.photoError = null; // but no "after" photo
      await tapText(tester, l10n.tryAgain);
      expect(find.text(l10n.beforeAfterUnavailable), findsOneWidget);
      _putPhotos(rig, 'done');
      await tapText(tester, l10n.tryAgain);
      expect(find.byType(Slider), findsOneWidget);
    });

    for (final language in ['he', 'ar', 'en']) {
      for (final (size, scale) in [
        (const Size(360, 640), 1.3),
        (const Size(320, 568), 1.3),
      ]) {
        testWidgets('layout $language, ${size.width} wide', (tester) async {
          put(_issue('open', type: IssueType.brokenSidewalk));
          put(_issue('planned', status: IssueStatus.planned, place: 1));
          put(_issue('done', status: IssueStatus.fixed, place: 2));
          _putPhotos(rig, 'done');
          await open(tester, size: size, textScale: scale, language: language);
          Future<void> expectGood() async {
            expect(tester.takeException(), isNull);
            await expectLater(
              tester,
              meetsGuideline(androidTapTargetGuideline),
            );
            await expectLater(
              tester,
              meetsGuideline(labeledTapTargetGuideline),
            );
          }

          await expectGood();
          await openCard(tester, 'open');
          await expectGood();
          await tapText(tester, l10n.seeItToo);
          await expectGood();
          await tester.tapAt(const Offset(20, 60));
          await tester.pumpAndSettle();
          await openCard(tester, 'done');
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pumpAndSettle();
          await expectGood();
        });
      }
    }
  });

  test('the map draws fixed issues below the open ones', () {
    expect(
      OpsIssuesMap.residentMarkerOrder([
        _issue('5', severity: 5),
        _issue('fixed', severity: 5, status: IssueStatus.fixed),
        _issue('urgent', isUrgent: true),
      ]).map((issue) => issue.id),
      ['fixed', 'urgent', '5'],
    );
  });
}

/// Refuses every transaction, like rules that were not deployed.
class _Refusing extends FakeFirebaseFirestore {
  int attempts = 0;

  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> transactionHandler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) {
    attempts++;
    throw FirebaseException(
      plugin: 'cloud_firestore',
      code: 'permission-denied',
    );
  }
}
