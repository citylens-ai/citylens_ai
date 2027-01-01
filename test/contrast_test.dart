// NFR-10: every text is readable in light and in dark mode, at 4.5:1 or more.
//
// The first group checks the color pairs of the theme. The second one opens
// the real screens and measures the drawn pixels around every text, so a
// fixed color in a widget is found too.

import 'dart:math';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/data/mock_data.dart';
import 'package:citylens_ai/features/appearance/appearance_controller.dart';
import 'package:citylens_ai/features/auth/chosen_role.dart';
import 'package:citylens_ai/features/ops_room/ops_issues_map.dart';
import 'package:citylens_ai/features/auth/user_role.dart';
import 'package:citylens_ai/features/close_task/ghost_camera_view.dart';
import 'package:citylens_ai/features/daily_route/task_card.dart';
import 'package:citylens_ai/features/report/location_picker_screen.dart';
import 'package:citylens_ai/features/ops_room/weekly_trend_chart.dart';
import 'package:citylens_ai/features/report/severity_picker.dart';
import 'package:citylens_ai/features/staff/staff_repository.dart';
import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/models/issue.dart';
import 'package:citylens_ai/features/drive_mode/drive_services.dart';
import 'package:citylens_ai/theme.dart';
import 'package:citylens_ai/widgets/issue_type_icon.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fake_report_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';
import 'fakes/map_cache.dart';
import 'widget_test.dart' show logIn, tapButton, tapText;

double contrast(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return (max(x, y) + 0.05) / (min(x, y) + 0.05);
}

/// (name, text color, background) for every pair the app uses.
List<(String, Color, Color)> textPairs(ThemeData theme) {
  final s = theme.colorScheme;
  final c = theme.extension<AppColors>()!;
  return [
    for (final (name, background) in [
      ('canvas', c.canvas),
      ('card', c.surfaceCard),
    ]) ...[
      ('text on $name', c.primaryInk, background),
      ('muted text on $name', c.mutedText, background),
      ('primary on $name', s.primary, background),
      ('error on $name', s.error, background),
    ],
    ('primary button', s.onPrimary, s.primary),
    ('secondary', s.onSecondary, s.secondary),
    ('primary container', s.onPrimaryContainer, s.primaryContainer),
    ('secondary container', s.onSecondaryContainer, s.secondaryContainer),
    ('error', s.onError, s.error),
    ('error container', s.onErrorContainer, s.errorContainer),
    ('tertiary', s.onTertiary, s.tertiary),
    for (final color in c.brandGradient.colors)
      ('text on the gradient', c.onNavy, color),
    ('navy', c.onNavy, c.navy),
    ('navy, muted', c.onNavyMuted, c.navy),
    ('calm tint', c.onCalmTint, c.calmTint),
    ('muted text on calm tint', c.mutedText, c.calmTint),
    ('urgent badge', c.onUrgentBadge, c.urgentBadge),
    ('subtle accent', c.onSubtleAccent, c.subtleAccent),
    ('amber', c.onAmber, c.amber),
    ('success', c.onSuccess, c.success),
    ('teal tint', c.onTealTint, c.tealTint),
    ('AI badge', c.onAiBadge, c.aiBadge),
    for (var level = 1; level <= 5; level++)
      ('severity $level', c.onSeverityColor(level), c.severityColor(level)),
    for (final (name, status) in [
      ('received', c.statusReceived),
      ('planned', c.statusPlanned),
      ('fixed', c.statusFixed),
    ])
      ('status $name', status.foreground, status.background),
    (
      'message bar',
      theme.snackBarTheme.contentTextStyle!.color!,
      theme.snackBarTheme.backgroundColor!,
    ),
    (
      'message bar action',
      theme.snackBarTheme.actionTextColor!,
      theme.snackBarTheme.backgroundColor!,
    ),
  ];
}

/// Texts the user can see now. A disabled control is left out, as in WCAG.
final Finder visibleTexts = find.byElementPredicate((element) {
  final hasText = switch (element.widget) {
    Text() => true,
    // What the user typed.
    EditableText(:final controller) => controller.text.isNotEmpty,
    _ => false,
  };
  if (!hasText) return false;
  var enabled = true;
  element.visitAncestorElements((ancestor) {
    enabled = switch (ancestor.widget) {
      ButtonStyleButton(enabled: false) => false,
      ChoiceChip(onSelected: null) => false,
      TextField(enabled: false) => false,
      _ => true,
    };
    return enabled;
  });
  return enabled;
}).hitTestable();

/// Checks every visible text, or only the ones inside [within] (a dialog or a
/// message: what is half covered behind it cannot be measured).
Future<void> expectReadable(
  WidgetTester tester,
  String where, {
  Finder? within,
}) async {
  final texts = within == null
      ? visibleTexts
      : find.descendant(of: within, matching: visibleTexts);
  expect(texts, findsWidgets, reason: where);
  await expectLater(
    tester,
    meetsGuideline(
      CustomMinimumContrastGuideline(
        finder: texts,
        description: 'Screen: $where',
      ),
    ),
  );
}

/// Starts the app in [mode], signed out.
Future<void> startApp(
  WidgetTester tester,
  ThemeMode mode, {
  FakeAuthRepository? auth,
  StaffRepository? staff,
  DriveServices? drive,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  addTearDown(() => appAppearance.value = ThemeMode.system);
  appAppearance.value = mode;

  final issues = FakeIssueRepository();
  mockRouteIssues.forEach(issues.put);
  await tester.pumpWidget(
    CityLensApp(
      authRepository: auth ?? FakeAuthRepository(),
      issueRepository: issues,
      photoProcessor: FakePhotoProcessor(),
      reportRepository: FakeReportRepository(issues: issues),
      locationService: FakeLocationService(),
      staffRepository: staff,
      drive: drive,
    ),
  );
  await tester.pumpAndSettle();
}

/// Shows one widget in the theme of [mode], without the app around it.
Future<void> showAlone(
  WidgetTester tester,
  ThemeMode mode,
  Widget screen,
) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildLightTheme(),
      darkTheme: buildDarkTheme(),
      themeMode: mode,
      locale: const Locale('he'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: screen,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> openMenu(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(mockMapCache);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (name, theme) in [
    ('light', buildLightTheme()),
    ('dark', buildDarkTheme()),
  ]) {
    group('color pairs, $name', () {
      for (final (pair, text, background) in textPairs(theme)) {
        test(pair, () {
          expect(contrast(text, background), greaterThanOrEqualTo(4.5));
        });
      }
    });
  }

  group('cards stand out from the background', () {
    for (final (name, theme) in [
      ('light', buildLightTheme()),
      ('dark', buildDarkTheme()),
    ]) {
      test(name, () {
        final c = theme.extension<AppColors>()!;
        expect(contrast(c.cardBorder, c.canvas), greaterThan(1.45));
        expect(contrast(c.surfaceCard, c.canvas), greaterThan(1.07));
        expect(theme.cardTheme.color, c.surfaceCard);
      });
    }

    test('dark cards, bars and sheets are green, not plum', () {
      final theme = buildDarkTheme();
      final c = theme.extension<AppColors>()!;
      for (final color in [
        c.surfaceCard,
        c.cardBorder,
        c.navy,
        ...c.brandGradient.colors,
        theme.dialogTheme.backgroundColor!,
        theme.bottomSheetTheme.backgroundColor!,
        theme.drawerTheme.backgroundColor!,
        theme.appBarTheme.backgroundColor!,
      ]) {
        expect(color.g, greaterThan(color.r), reason: '$color');
      }
    });
  });

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    group('screens, ${mode.name}', () {
      testWidgets('S-1 with errors, password reset, S-11', (tester) async {
        await startApp(tester, mode);
        await expectReadable(tester, 'S-1');

        await tapText(tester, 'כניסה');
        await expectReadable(tester, 'S-1, empty fields');

        await logIn(tester, 'resident@test.com', password: 'wrong-password');
        await expectReadable(tester, 'S-1, wrong password');

        await tapText(tester, 'שכחתי סיסמה');
        await expectReadable(tester, 'password reset');
        await tapText(tester, 'ביטול');

        await tapText(tester, 'אין לך חשבון? הרשמה');
        await expectReadable(tester, 'S-11');
        await tapButton(tester, 'יצירת חשבון');
        await expectReadable(tester, 'S-11, empty fields');
      });

      testWidgets('S-0, S-1 for the crew, message after the sign-in', (
        tester,
      ) async {
        chosenRole.value = null;
        await startApp(tester, mode);
        await expectReadable(tester, 'S-0');
        await tapText(tester, 'צוות');
        await expectReadable(tester, 'S-1, crew');
        await logIn(tester, 'manager@test.com');
        expect(find.text('נכנסת לחשבון מנהל'), findsOneWidget);
        // Only the message: the markers of S-8 can be half under it, and they
        // are checked on S-8 itself, below. Not expectReadable: the message
        // lets touches through, so that one does not see it.
        await expectLater(
          tester,
          meetsGuideline(
            CustomMinimumContrastGuideline(
              finder: find.text('נכנסת לחשבון מנהל'),
              description: 'message about the role',
            ),
          ),
        );
      });

      testWidgets('resident: S-6, side menu, S-7', (tester) async {
        await startApp(tester, mode);
        await logIn(tester, 'resident@test.com');
        await expectReadable(tester, 'S-6');
        await openMenu(tester);
        await expectReadable(tester, 'side menu');
        await tapText(tester, 'הדיווחים שלי');
        await expectReadable(tester, 'S-7');
      });

      testWidgets('resident: S-9 and the card of an issue', (tester) async {
        await startApp(tester, mode);
        await logIn(tester, 'resident@test.com');
        await openMenu(tester);
        await tapText(tester, 'מפת הכפר');
        await expectReadable(tester, 'S-9');
        await tester.tap(find.byType(VillageMarker).last);
        await tester.pumpAndSettle();
        await expectReadable(tester, 'S-9, issue');
      });

      testWidgets('crew: S-2 and S-5', (tester) async {
        chosenRole.value = UserRole.crew; // no message about the role
        await startApp(tester, mode);
        await logIn(tester, 'crew@test.com');
        await expectReadable(tester, 'S-2');
        await tester.ensureVisible(find.byType(TaskCard).first);
        await tester.pumpAndSettle();
        await expectReadable(tester, 'S-2, task list');
        await tester.tap(find.byType(TaskCard).first);
        await tester.pumpAndSettle();
        expect(find.text('פרטי משימה'), findsOneWidget);
        await expectReadable(tester, 'S-5');
        // Why the task cannot be closed yet, at the end of the screen.
        await tester.ensureVisible(find.text('סגור משימה'));
        await tester.pumpAndSettle();
        await expectReadable(tester, 'S-5, closing');
      });

      testWidgets('manager: S-8, filter, issue sheet, metrics', (tester) async {
        chosenRole.value = UserRole.manager; // no message about the role
        await startApp(tester, mode);
        await logIn(tester, 'manager@test.com');
        await expectReadable(tester, 'S-8 map');

        await tapText(tester, 'חומרה: הכול');
        await expectReadable(tester, 'S-8 filter');
        await tapText(tester, '4 ומעלה');

        await tester.tap(find.byIcon(IssueType.pothole.icon).first);
        await tester.pumpAndSettle();
        await expectReadable(tester, 'S-8 issue sheet');
        await tester.tapAt(const Offset(180, 60));
        await tester.pumpAndSettle();

        await tapText(tester, 'סטטוס ומשימות');
        await expectReadable(tester, 'S-8 status');
        await tapText(tester, 'מדדים');
        await expectReadable(tester, 'S-8 metrics');
        await tester.ensureVisible(find.byType(WeeklyTrendChart));
        await tester.pumpAndSettle();
        await expectReadable(tester, 'S-8 weekly chart');
      });

      testWidgets('S-6 severity buttons', (tester) async {
        for (var level = 1; level <= 5; level++) {
          await showAlone(
            tester,
            mode,
            Scaffold(
              body: Card(
                child: SeverityPicker(severity: level, onChanged: (_) {}),
              ),
            ),
          );
          await expectReadable(tester, 'severity $level chosen');
        }
      });

      testWidgets('map picker', (tester) async {
        await showAlone(tester, mode, const LocationPickerScreen());
        await expectReadable(tester, 'map picker');
      });

      testWidgets('camera overlay', (tester) async {
        await showAlone(
          tester,
          mode,
          const Scaffold(
            backgroundColor: Colors.black,
            body: GhostCameraView(preview: SizedBox(width: 300, height: 400)),
          ),
        );
        await expectReadable(tester, 'camera overlay');
      });
    });
  }
}
