// S-3 Drive mode and S-4 Detections review are closed for users in Sprint 01
// (mock data, see route_access.dart). The code is kept for Sprint 2, so these
// tests open the screens directly, without the app's routes.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:citylens_ai/l10n/app_localizations.dart';
import 'package:citylens_ai/routes.dart';
import 'package:citylens_ai/screens/detections_review_screen.dart';
import 'package:citylens_ai/screens/drive_mode_screen.dart';
import 'package:citylens_ai/theme.dart';

import 'widget_test.dart' show goBack, tapText;

const openDrive = 'open drive mode';

/// A small app: a start page (in place of S-2), S-3 and S-4.
Future<AppLocalizations> openDriveMode(
  WidgetTester tester,
  String language, {
  double textScale = 1.0,
}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      routes: {
        AppRoutes.driveMode: (_) => const DriveModeScreen(),
        AppRoutes.detectionsReview: (_) => const DetectionsReviewScreen(),
      },
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.driveMode),
            child: const Text(openDrive),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tapText(tester, openDrive);
  return AppLocalizations.of(tester.element(find.byType(DriveModeScreen)));
}

void main() {
  for (final language in ['he', 'ar', 'en']) {
    testWidgets('S-3 and S-4 fit at 130% text in $language', (tester) async {
      final l10n = await openDriveMode(tester, language, textScale: 1.3);
      await tapText(tester, l10n.endDrive);
      // Confirmation dialog: its "End drive" button is the last match.
      await tester.tap(find.text(l10n.endDrive).last);
      await tester.pumpAndSettle();
      expect(find.byType(DetectionsReviewScreen), findsOneWidget);
    });
  }

  testWidgets('End drive asks first: Cancel stays on S-3', (tester) async {
    await openDriveMode(tester, 'he');
    await tapText(tester, 'סיום נסיעה');
    expect(find.text('לסיים את הנסיעה?'), findsOneWidget);
    await tapText(tester, 'ביטול');
    expect(find.text('מצב נסיעה'), findsOneWidget); // still on S-3

    // The AppBar back arrow asks too.
    await goBack(tester);
    expect(find.text('לסיים את הנסיעה?'), findsOneWidget);
    await tapText(tester, 'ביטול');
    expect(find.text('מצב נסיעה'), findsOneWidget);
  });

  testWidgets('S-4 goes through the findings and returns', (tester) async {
    await openDriveMode(tester, 'he');
    await tapText(tester, 'סיום נסיעה');
    await tester.tap(find.text('סיום נסיעה').last);
    await tester.pumpAndSettle();
    expect(find.text('1 מתוך 3'), findsOneWidget);
    await tapText(tester, 'הממצא הבא');
    expect(find.text('2 מתוך 3'), findsOneWidget);
    await tapText(tester, 'סיום וחזרה למסלול');
    expect(find.text(openDrive), findsOneWidget);
  });
}
