// Tests for S-7 My reports from real data (SF-2, FR-7): the resident's own
// reports, newest first, with the live status of each issue. Read-only in
// Sprint 01 (edit and delete, FR-31, come in M4).

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:citylens_ai/locale_controller.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/features/report/report.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'new_report_test.dart'
    show ReportRig, openNewReport, reveal, sendLabel, tapButton;

const me = 'resident@test.com';

/// Adds a report of [userId] and its issue, as if sent [daysAgo] days ago.
void addReport(
  ReportRig rig,
  String id, {
  String userId = me,
  IssueType type = IssueType.pothole,
  IssueStatus status = IssueStatus.received,
  int daysAgo = 0,
  String description = '',
  bool waitingToSend = false,
}) {
  final createdAt = DateTime(2026, 12, 13).subtract(Duration(days: daysAgo));
  rig.reports.issues.put(issue('issue-$id', type: type, status: status));
  rig.reports.putReport(
    Report(
      id: id,
      userId: userId,
      issueId: 'issue-$id',
      photoId: 'photo-$id',
      type: type,
      description: description,
      createdAt: createdAt,
      waitingToSend: waitingToSend,
    ),
  );
}

Issue issue(
  String id, {
  IssueType type = IssueType.pothole,
  IssueStatus status = IssueStatus.received,
}) => Issue(
  id: id,
  type: type,
  severity: 3,
  status: status,
  lat: 32.71,
  lng: 35.56,
  geohash: 'svc614wj8',
  priorityScore: 32,
  reportersCount: 1,
  createdAt: DateTime(2026, 12, 1),
  descriptionHe: '',
  descriptionAr: '',
  photoId: 'photo-$id',
  classificationPending: true,
);

/// Logs in and opens S-7 from the S-6 button.
Future<void> openMyReports(
  WidgetTester tester,
  ReportRig rig, {
  double textScale = 1.0,
  String? language,
  String myReportsLabel = 'הדיווחים שלי',
}) async {
  await openNewReport(tester, rig, textScale: textScale, language: language);
  await tapButton(tester, myReportsLabel);
}

void main() {
  late Directory dir;
  late ReportRig rig;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setAppLanguage('he');
    dir = Directory.systemTemp.createTempSync('citylens_my_reports_test');
    rig = ReportRig(dir);
  });

  tearDown(() {
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  testWidgets('no reports yet: a message', (tester) async {
    await openMyReports(tester, rig);
    expect(find.text('עדיין אין לך דיווחים.'), findsOneWidget);
  });

  testWidgets('own reports only, newest first, status from the issue', (
    tester,
  ) async {
    addReport(
      rig,
      'old',
      type: IssueType.waste,
      daysAgo: 5,
      status: IssueStatus.fixed,
      description: 'שקיות ליד הפח',
    );
    addReport(
      rig,
      'new',
      type: IssueType.brokenLight,
      status: IssueStatus.planned,
    );
    addReport(
      rig,
      'other',
      userId: 'someone@else.com',
      type: IssueType.brokenSidewalk,
    );
    await openMyReports(tester, rig);

    // Newest first: "broken light" (today) above "waste" (5 days ago).
    final light = tester.getTopLeft(find.text('פנס שבור'));
    final waste = tester.getTopLeft(find.text('פסולת'));
    expect(light.dy, lessThan(waste.dy));
    expect(find.text('מדרכה שבורה'), findsNothing); // not mine
    expect(find.text('מתוכנן'), findsOneWidget);
    expect(find.text('תוקן'), findsOneWidget);
    expect(find.textContaining('שקיות ליד הפח'), findsOneWidget);
    expect(find.textContaining('13 בדצמ'), findsOneWidget);
    expect(find.textContaining('8 בדצמ'), findsOneWidget);

    // Read-only in Sprint 01: no edit/delete menu.
    expect(find.byIcon(Icons.more_vert), findsNothing);
  });

  testWidgets('the status changes live when the crew updates the issue', (
    tester,
  ) async {
    addReport(rig, 'r1');
    await openMyReports(tester, rig);
    expect(find.text('התקבל'), findsOneWidget);

    rig.reports.issues.put(issue('issue-r1', status: IssueStatus.planned));
    await tester.pumpAndSettle();
    expect(find.text('מתוכנן'), findsOneWidget);
    expect(find.text('התקבל'), findsNothing);
  });

  testWidgets('a report sent from S-6 appears in S-7', (tester) async {
    await openNewReport(tester, rig);
    await tapButton(tester, 'צלם תמונה');
    await tapButton(tester, sendLabel);
    await tapButton(tester, 'הדיווחים שלי');

    expect(find.text('פנס שבור'), findsOneWidget);
    expect(find.text('התקבל'), findsOneWidget);
    expect(find.textContaining('פנס רחוב שבור ליד צומת'), findsOneWidget);

    // "New report" goes back to S-6, which still shows the result.
    await tapButton(tester, 'דיווח חדש');
    expect(find.text('הדיווח נשלח. תודה!'), findsOneWidget);
  });

  testWidgets('a report saved only on the device: "waiting to send"', (
    tester,
  ) async {
    addReport(rig, 'r1', waitingToSend: true);
    await openMyReports(tester, rig);
    expect(find.text('ממתין לשליחה'), findsOneWidget);
    expect(find.text('התקבל'), findsNothing);
  });

  testWidgets('a waiting report joins another issue: shows its status', (
    tester,
  ) async {
    addReport(rig, 'r1', waitingToSend: true);
    await openMyReports(tester, rig);
    rig.reports.issues.put(issue('of-others', status: IssueStatus.planned));
    rig.reports.putReport(
      Report(
        id: 'r1',
        userId: me,
        issueId: 'of-others',
        photoId: 'photo-r1',
        type: IssueType.pothole,
        description: '',
        createdAt: DateTime(2026, 12, 13),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('ממתין לשליחה'), findsNothing);
    expect(find.text('מתוכנן'), findsOneWidget);
  });

  testWidgets('a load error shows a message', (tester) async {
    rig.reports.watchError = Exception('permission-denied');
    await openMyReports(tester, rig);
    expect(
      find.text('לא ניתן לטעון את הדיווחים. בדקו את החיבור ונסו שוב.'),
      findsOneWidget,
    );
  });

  // Every card at 130% text in every language: any overflow fails the test.
  for (final (language, label) in [
    ('he', 'הדיווחים שלי'),
    ('ar', 'بلاغاتي'),
    ('en', 'My reports'),
  ]) {
    testWidgets('fits at 130% text in $language', (tester) async {
      addReport(
        rig,
        'a',
        type: IssueType.brokenSidewalk,
        status: IssueStatus.planned,
        description: 'א' * 120,
      );
      addReport(
        rig,
        'b',
        type: IssueType.brokenLight,
        daysAgo: 1,
        waitingToSend: true,
      );
      addReport(
        rig,
        'c',
        type: IssueType.other,
        daysAgo: 2,
        status: IssueStatus.fixed,
      );
      await openMyReports(
        tester,
        rig,
        textScale: 1.3,
        language: language,
        myReportsLabel: label,
      );
      await reveal(tester, find.byType(Card).last);
    });
  }
}
