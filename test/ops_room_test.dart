import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/features/ops_room/issue_card.dart';
import 'package:citylens_ai/features/ops_room/metric_card.dart';
import 'package:citylens_ai/features/ops_room/ops_issues_map.dart';
import 'package:citylens_ai/features/priority/priority_context.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/l10n/labels.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fakes/fake_photo_processor.dart';
import 'fakes/fake_rain_source.dart';

// S-8 ops room (SF-6, FR-24, FR-25), in Hebrew.

Issue _issue(
  String id,
  IssueType type,
  int severity, {
  IssueStatus status = IssueStatus.received,
  bool urgent = false,
  int reporters = 1,
}) => Issue(
  id: id,
  type: type,
  severity: severity,
  status: status,
  lat: 32.70 + severity / 1000,
  lng: 35.30,
  geohash: 's00000000',
  priorityScore: 10 * severity + 2,
  reportersCount: reporters,
  createdAt: DateTime.now().subtract(const Duration(days: 2)),
  descriptionHe: 'תיאור $id',
  descriptionAr: 'ar $id',
  isUrgent: urgent,
  closedAt: status == IssueStatus.fixed ? DateTime.now() : null,
);

/// Open issues with different types, so each list row has its own title.
final _issues = [
  _issue('pothole', IssueType.pothole, 5),
  _issue('light', IssueType.brokenLight, 2),
  _issue('waste', IssueType.waste, 4),
  _issue('done', IssueType.brokenSidewalk, 3, status: IssueStatus.fixed),
];

/// Starts the app, signs in as manager (home = S-8).
Future<FakeIssueRepository> openOpsRoom(
  WidgetTester tester, {
  List<Issue>? issues,
  PriorityContext? priority,
  Object? loadError,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);

  final repo = FakeIssueRepository()..watchError = loadError;
  (issues ?? _issues).forEach(repo.put);
  await tester.pumpWidget(
    CityLensApp(
      authRepository: FakeAuthRepository(),
      issueRepository: repo,
      photoProcessor: FakePhotoProcessor(),
      priorityContext: priority,
    ),
  );
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).at(0), 'manager@test.com');
  await tester.enterText(
    find.byType(TextFormField).at(1),
    FakeAuthRepository.testPassword,
  );
  await tester.tap(find.text('כניסה'));
  await tester.pumpAndSettle();
  return repo;
}

Future<void> tapText(WidgetTester tester, String text) async {
  // ListView builds only what is on screen. A drag would land on the map
  // (which takes the gesture), so move the vertical list to its end.
  if (find.text(text).evaluate().isEmpty) {
    final list = tester.state<ScrollableState>(
      find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    list.position.jumpTo(list.position.maxScrollExtent);
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('S-8 shows the open issues on the map and in the list', (
    tester,
  ) async {
    await openOpsRoom(tester);

    expect(find.text('חדר מצב'), findsOneWidget);
    expect(find.text('מפה חיה'), findsOneWidget);
    expect(find.text('מדדים'), findsOneWidget);
    expect(find.byType(OpsIssuesMap), findsOneWidget);
    // Open only by default: 3 of 4.
    expect(find.text('3 תקלות'), findsOneWidget);
    expect(find.text('מדרכה שבורה'), findsNothing);
  });

  testWidgets('filter "4 and up", then a filter with no results and clear '
      '(US-8)', (tester) async {
    await openOpsRoom(tester);

    await tapText(tester, 'חומרה: הכול');
    await tapText(tester, '4 ומעלה');
    expect(find.text('2 תקלות'), findsOneWidget);
    expect(find.text('חומרה: 4 ומעלה'), findsOneWidget);

    await tapText(tester, 'סוג: הכול');
    await tapText(tester, 'פנס שבור'); // severity 2: no match
    expect(find.text('אין תקלות מתאימות'), findsOneWidget);
    expect(find.byType(OpsIssuesMap), findsNothing);

    await tapText(tester, 'נקה סינון');
    expect(find.text('3 תקלות'), findsOneWidget);
  });

  testWidgets('mark urgent and cancel it (FR-25)', (tester) async {
    final repo = await openOpsRoom(tester);

    await tapText(tester, 'פנס שבור');
    await tapText(tester, 'סמן כדחופה');
    expect(repo.issues['light']!.isUrgent, isTrue);
    expect(find.text('התקלה סומנה כדחופה'), findsOneWidget);
    // Urgent goes first in the list, with the badge.
    expect(find.text('דחופה'), findsOneWidget);

    await tapText(tester, 'פנס שבור');
    await tapText(tester, 'בטל דחופה');
    expect(repo.issues['light']!.isUrgent, isFalse);
  });

  testWidgets('the issue sheet explains the priority (SF-3, FR-41)', (
    tester,
  ) async {
    await openOpsRoom(tester);
    await tapText(tester, 'בור בכביש');
    // Severity 5, one reporter, opened 2 days ago.
    expect(
      find.text('עדיפות 54: חומרה 5 (50) · מדווח אחד (2) · ממתינה 2 ימים (2)'),
      findsOneWidget,
    );
  });

  /// The types in the list, from top to bottom.
  List<String?> rows(WidgetTester tester) => [
    for (final card in tester.widgetList<IssueCard>(find.byType(IssueCard)))
      card.issue.type.label(lookupAppLocalizations(const Locale('he'))),
  ];

  testWidgets('a new reporter moves an issue up at once (SF-9)', (
    tester,
  ) async {
    final repo = await openOpsRoom(
      tester,
      issues: [
        _issue('light', IssueType.brokenLight, 3, reporters: 2),
        _issue('waste', IssueType.waste, 3),
      ],
    );
    expect(rows(tester), ['פנס שבור', 'פסולת']);

    repo.put(_issue('waste', IssueType.waste, 3, reporters: 3));
    await tester.pumpAndSettle();
    expect(rows(tester), ['פסולת', 'פנס שבור']);
  });

  testWidgets('the list uses the boosts of this device (SF-3)', (tester) async {
    final priority = PriorityContext(rain: FakeRainSource(mm: 5));
    addTearDown(priority.dispose);
    await openOpsRoom(
      tester,
      priority: priority,
      issues: [
        _issue('light', IssueType.brokenLight, 3, reporters: 2),
        _issue('pothole', IssueType.pothole, 3), // rain: + 5
      ],
    );
    expect(rows(tester), ['בור בכביש', 'פנס שבור']);
  });

  testWidgets('a failed urgent change shows a message', (tester) async {
    final repo = await openOpsRoom(tester);
    repo.urgentError = StateError('permission-denied');

    await tapText(tester, 'פנס שבור');
    await tapText(tester, 'סמן כדחופה');
    expect(find.text('לא ניתן לעדכן. נסה שוב'), findsOneWidget);
    expect(repo.issues['light']!.isUrgent, isFalse);
  });

  testWidgets('an issue opens its task details (S-5)', (tester) async {
    await openOpsRoom(tester);

    await tapText(tester, 'בור בכביש');
    await tapText(tester, 'פרטי משימה');
    expect(find.text('תיאור pothole'), findsOneWidget);
  });

  testWidgets('issues that do not load show a message', (tester) async {
    await openOpsRoom(tester, loadError: StateError('permission-denied'));
    expect(find.byIcon(Icons.cloud_off), findsOneWidget);
    expect(find.byType(OpsIssuesMap), findsNothing);
  });

  testWidgets('no issues at all', (tester) async {
    await openOpsRoom(tester, issues: []);
    expect(find.text('אין עדיין תקלות'), findsOneWidget);
  });

  testWidgets('the metrics tab shows real numbers from the same issues', (
    tester,
  ) async {
    await openOpsRoom(
      tester,
      issues: [..._issues, _issue('u', IssueType.other, 1, urgent: true)],
    );

    await tester.tap(find.text('מדדים'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('פתוחות'),
          matching: find.byType(MetricCard),
        ),
        matching: find.text('4'),
      ),
      findsOneWidget,
    );
    expect(find.text('2.0'), findsOneWidget); // average waiting days
    // Urgent 1 and fixed this week 1, plus one per type with one issue.
    expect(find.text('1'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('תקלות פתוחות לפי סוג'),
      200,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
  });
}
