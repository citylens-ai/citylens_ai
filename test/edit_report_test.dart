// SF-19 (FR-31): a resident corrects the type and the text of a sent report.

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:citylens_ai/features/report/edit_report_view.dart';
import 'package:citylens_ai/features/report/firestore_report_repository.dart';
import 'package:citylens_ai/features/report/report.dart';
import 'package:citylens_ai/features/report/report_repository.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/l10n/labels.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'my_reports_test.dart' show addReport, openMyReports;
import 'new_report_test.dart' show ReportRig;

void main() {
  group('saving', () {
    late FakeFirebaseFirestore server;
    late FirestoreReportRepository repository;
    setUp(() {
      server = FakeFirebaseFirestore();
      repository = FirestoreReportRepository(server);
    });

    Future<Report> send(String user, String id) async {
      await repository.submit(
        NewReport(
          ids: ReportIds(reportId: id, issueId: 'issue-$id', photoId: 'p-$id'),
          userId: user,
          type: IssueType.pothole,
          severity: 3,
          lat: 32.71,
          lng: 35.56,
          description: 'before',
          descriptionHe: 'he',
          descriptionAr: 'ar',
          descriptionEn: null,
          classificationPending: false,
          jpeg: Uint8List(3),
        ),
      );
      return (await repository.watchMyReports(user).first).firstWhere(
        (r) => r.id == id,
      );
    }

    Future<Map<String, dynamic>> read(String path) async =>
        (await server.doc(path).get()).data()!;
    Future<EditOutcome> edit(Report report, IssueType type) =>
        repository.edit(report, type: type, description: 'after');

    test('a new type changes the report and its issue, nothing else', () async {
      final report = await send('a', '1');
      final issue = await read('issues/issue-1');
      final before = await read('reports/1');
      expect(await edit(report, IssueType.waste), EditOutcome.saved);
      expect(await read('issues/issue-1'), {...issue, 'type': 'waste'});
      expect(await read('reports/1'), {
        ...before,
        'type': 'waste',
        'description': 'after',
      });
    });

    test('after somebody joined: the text only, for both', () async {
      final first = await send('a', '1');
      final second = await send('b', '2');
      expect(second.issueId, 'issue-1');
      for (final report in [first, second]) {
        expect(await edit(report, IssueType.waste), EditOutcome.typeLocked);
        expect((await read('reports/${report.id}'))['description'], 'before');
        expect(await edit(report, IssueType.pothole), EditOutcome.saved);
        expect((await read('reports/${report.id}'))['description'], 'after');
      }
      expect((await read('issues/issue-1'))['type'], 'pothole');
    });

    test('an issue from Sprint 01, without a record: the text only', () async {
      final report = await send('a', '1');
      await server.doc('issues/issue-1/reporters/a').delete();
      expect(await edit(report, IssueType.waste), EditOutcome.typeLocked);
      expect(await edit(report, IssueType.pothole), EditOutcome.saved);
    });

    test('planned, fixed or gone in the meantime: nothing is saved', () async {
      final report = await send('a', '1');
      for (final status in ['planned', 'fixed']) {
        await server.doc('issues/issue-1').update({'status': status});
        expect(await edit(report, IssueType.pothole), EditOutcome.locked);
      }
      expect((await read('reports/1'))['description'], 'before');
      await server.doc('issues/issue-1').delete();
      expect(await edit(report, IssueType.pothole), EditOutcome.locked);
    });

    test('no answer: it says so and does not wait for ever', () async {
      final report = await send('a', '1');
      final slow = FirestoreReportRepository(
        server,
        const Duration(milliseconds: 20),
        SaveHooks(beforeCommit: (_) => Completer<void>().future),
      );
      await expectLater(
        slow.edit(report, type: IssueType.waste, description: 'after'),
        throwsA(isA<TimeoutException>()),
      );
      expect((await read('reports/1'))['description'], 'before');
    });
  });

  group('S-7 and the edit screen', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));
    late ReportRig rig;
    late AppLocalizations l10n;

    Future<void> open(
      WidgetTester tester, {
      IssueStatus status = IssueStatus.received,
      bool waiting = false,
    }) async {
      final dir = Directory.systemTemp.createTempSync('citylens_edit');
      addTearDown(() => dir.deleteSync(recursive: true));
      rig = ReportRig(dir);
      l10n = lookupAppLocalizations(const Locale('he'));
      addReport(
        rig,
        '1',
        status: status,
        description: 'TEXT',
        waitingToSend: waiting,
      );
      // The issue of a report that opened it has the photo of the report.
      final issue = (await rig.reports.issues.getIssue('issue-1'))!;
      rig.reports.issues.put(_with(issue));
      await openMyReports(tester, rig);
    }

    Future<void> startEdit(WidgetTester tester) async {
      await tester.tap(find.text(l10n.editAction));
      await tester.pumpAndSettle();
      expect(find.byType(EditReportView), findsOneWidget);
    }

    Future<void> chooseType(WidgetTester tester, IssueType type) async {
      await tester.tap(find.byType(DropdownButtonFormField<IssueType>));
      await tester.pumpAndSettle();
      await tester.tap(find.text(type.label(l10n)).last);
      await tester.pumpAndSettle();
    }

    Future<void> save(WidgetTester tester) async {
      await tester.tap(find.text(l10n.saveChanges));
      await tester.pumpAndSettle();
    }

    bool canSave(WidgetTester tester) => tester
        .widget<FilledButton>(
          find.ancestor(
            of: find.text(l10n.saveChanges),
            matching: find.bySubtype<FilledButton>(),
          ),
        )
        .enabled;

    testWidgets('type and text are saved, and S-7 shows them', (tester) async {
      await open(tester);
      await startEdit(tester);
      expect(canSave(tester), isFalse);
      await chooseType(tester, IssueType.waste);
      await tester.enterText(find.byType(TextField), '  NEW  ');
      await tester.pump();
      await save(tester);
      expect(find.byType(EditReportView), findsNothing);
      expect(find.text(l10n.changesSaved), findsOneWidget);
      expect(find.text(IssueType.waste.label(l10n)), findsOneWidget);
      expect(find.textContaining('NEW'), findsOneWidget);
      expect(rig.reports.reports['1']!.description, 'NEW');
      final issue = await rig.reports.issues.getIssue('issue-1');
      expect(issue!.type, IssueType.waste);
    });

    testWidgets('somebody joined: the type is locked, the text is not', (
      tester,
    ) async {
      await open(tester);
      await startEdit(tester);
      await chooseType(tester, IssueType.waste);
      // It happens while the screen is open.
      final issue = (await rig.reports.issues.getIssue('issue-1'))!;
      rig.reports.issues.put(_with(issue, reporters: 2));
      await tester.pumpAndSettle();
      expect(find.text(l10n.reportTypeLocked), findsOneWidget);
      expect(find.text(IssueType.pothole.label(l10n)), findsOneWidget);
      expect(canSave(tester), isFalse);
      await tester.enterText(find.byType(TextField), 'NEW');
      await tester.pump();
      await save(tester);
      expect(rig.reports.reports['1']!.type, IssueType.pothole);
      expect(rig.reports.reports['1']!.description, 'NEW');
    });

    testWidgets('planned while the screen is open: locked', (tester) async {
      await open(tester);
      await startEdit(tester);
      await tester.enterText(find.byType(TextField), 'NEW');
      final issue = (await rig.reports.issues.getIssue('issue-1'))!;
      rig.reports.issues.put(_with(issue, status: IssueStatus.planned));
      await tester.pumpAndSettle();
      expect(find.text(l10n.reportLockedTooltip), findsOneWidget);
      expect(canSave(tester), isFalse);
      expect(find.text('NEW'), findsOneWidget); // can still be read
    });

    testWidgets('no connection: said, and the text stays', (tester) async {
      await open(tester);
      await startEdit(tester);
      await tester.enterText(find.byType(TextField), 'NEW');
      await tester.pump();
      rig.reports.failNextEdit = FirebaseException(plugin: 'test');
      await save(tester);
      expect(find.text(l10n.changesNotSaved), findsOneWidget);
      expect(find.text('NEW'), findsOneWidget);
      await save(tester);
      expect(rig.reports.reports['1']!.description, 'NEW');
    });

    for (final (status, reason) in [
      (IssueStatus.planned, (AppLocalizations l) => l.reportLockedTooltip),
      (IssueStatus.fixed, (AppLocalizations l) => l.reportFixedTooltip),
    ]) {
      testWidgets('${status.name}: a lock that says why', (tester) async {
        await open(tester, status: status);
        expect(find.text(l10n.editAction), findsNothing);
        await tester.tap(find.byIcon(Icons.lock_outline));
        await tester.pumpAndSettle();
        expect(find.text(reason(l10n)), findsOneWidget);
        await tester.pump(const Duration(seconds: 5));
        await tester.pumpAndSettle();
      });
    }

    testWidgets('a report that waits to be sent has neither', (tester) async {
      await open(tester, waiting: true);
      expect(find.text(l10n.editAction), findsNothing);
      expect(find.byIcon(Icons.lock_outline), findsNothing);
    });
  });
}

/// The issue that report 1 opened, as it is now.
Issue _with(Issue issue, {int reporters = 1, IssueStatus? status}) => Issue(
  id: issue.id,
  type: issue.type,
  severity: issue.severity,
  status: status ?? issue.status,
  lat: issue.lat,
  lng: issue.lng,
  geohash: issue.geohash,
  priorityScore: issue.priorityScore,
  reportersCount: reporters,
  createdAt: issue.createdAt,
  descriptionHe: issue.descriptionHe,
  descriptionAr: issue.descriptionAr,
  photoId: 'photo-1',
  classificationPending: issue.classificationPending,
);
