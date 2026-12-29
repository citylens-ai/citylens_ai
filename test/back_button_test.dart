import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:citylens_ai/app.dart';
import 'package:citylens_ai/data/mock_data.dart';
import 'package:citylens_ai/features/auth/login_screen.dart';
import 'package:citylens_ai/features/auth/role_selection_screen.dart';
import 'package:citylens_ai/features/daily_route/daily_route_screen.dart';
import 'package:citylens_ai/features/ops_room/dashboard_screen.dart';
import 'package:citylens_ai/features/report/my_reports_screen.dart';
import 'package:citylens_ai/features/report/new_report_screen.dart';
import 'package:citylens_ai/routes.dart';
import 'package:citylens_ai/widgets/app_drawer.dart';
import 'package:citylens_ai/widgets/language_menu_button.dart';

import 'fake_auth_repository.dart';
import 'fake_issue_repository.dart';
import 'fake_report_repository.dart';
import 'fakes/fake_location_service.dart';
import 'fakes/fake_photo_processor.dart';

/// The Back button as Android sees it. Flutter tells Android in advance
/// (`setFrameworkHandlesBack`) whether it wants the next Back. If not, Android
/// closes the app without asking Flutter. `tester.binding.handlePopRoute()`
/// alone skips that step, so it cannot find this kind of bug.
class AndroidBack {
  AndroidBack(this.tester) {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemNavigator.setFrameworkHandlesBack') {
          _flutterHandlesBack = call.arguments as bool;
        }
        if (call.method == 'SystemNavigator.pop') appClosed = true;
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
  }

  final WidgetTester tester;
  bool _flutterHandlesBack = false;
  bool appClosed = false;

  Future<void> press() async {
    if (_flutterHandlesBack) {
      await tester.binding.handlePopRoute();
    } else {
      appClosed = true;
    }
    await tester.pumpAndSettle();
  }
}

Future<AndroidBack> startApp(WidgetTester tester, {String? email}) async {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final back = AndroidBack(tester);

  final issues = FakeIssueRepository();
  mockRouteIssues.forEach(issues.put);
  await tester.pumpWidget(
    CityLensApp(
      authRepository: FakeAuthRepository(),
      issueRepository: issues,
      photoProcessor: FakePhotoProcessor(),
      reportRepository: FakeReportRepository(issues: issues),
      locationService: FakeLocationService(),
    ),
  );
  await tester.pumpAndSettle();
  if (email != null) {
    await tester.enterText(find.byType(TextFormField).at(0), email);
    await tester.enterText(
      find.byType(TextFormField).at(1),
      FakeAuthRepository.testPassword,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'כניסה'));
    await tester.pumpAndSettle();
  }
  return back;
}

Future<void> openRoute(WidgetTester tester, String route) async {
  tester.state<NavigatorState>(find.byType(Navigator).first).pushNamed(route);
  await tester.pumpAndSettle();
}

void main() {
  // The home screen of each role, and the menu screens above it.
  final screens = <(String, String?, Type)>[
    ('resident@test.com', null, NewReportScreen),
    ('resident@test.com', AppRoutes.myReports, MyReportsScreen),
    ('crew@test.com', null, DailyRouteScreen),
    ('manager@test.com', null, DashboardScreen),
    ('manager@test.com', AppRoutes.dailyRoute, DailyRouteScreen),
  ];

  for (final (email, route, screen) in screens) {
    testWidgets('$screen ($email): Back closes only the side menu', (
      tester,
    ) async {
      final back = await startApp(tester, email: email);
      if (route != null) await openRoute(tester, route);

      tester
          .state<ScaffoldState>(
            find.descendant(
              of: find.byType(screen),
              matching: find.byType(Scaffold),
            ),
          )
          .openDrawer();
      await tester.pumpAndSettle();
      expect(find.byType(AppDrawer), findsOneWidget);

      await back.press();
      expect(back.appClosed, isFalse);
      expect(find.byType(AppDrawer), findsNothing);
      expect(find.byType(screen), findsOneWidget);

      // The next Back leaves the screen: home closes, others go home.
      await back.press();
      expect(back.appClosed, route == null);
      if (route != null) expect(find.byType(screen), findsNothing);
    });

    testWidgets('$screen ($email): Back closes only the language menu', (
      tester,
    ) async {
      final back = await startApp(tester, email: email);
      if (route != null) await openRoute(tester, route);

      await tester.tap(find.byType(LanguageMenuButton));
      await tester.pumpAndSettle();
      expect(find.byType(MenuItemButton), findsNWidgets(3));

      await back.press();
      expect(back.appClosed, isFalse);
      expect(find.byType(MenuItemButton), findsNothing);
      expect(find.byType(screen), findsOneWidget);

      await back.press();
      expect(back.appClosed, route == null);
    });
  }

  testWidgets('S-1: Back closes only the language menu', (tester) async {
    final back = await startApp(tester);
    await tester.tap(find.byType(LanguageMenuButton));
    await tester.pumpAndSettle();
    await back.press();
    expect(back.appClosed, isFalse);
    expect(find.byType(MenuItemButton), findsNothing);
    expect(find.byType(LoginScreen), findsOneWidget);
    // Then it leads to S-0, the first screen, and from there out of the app.
    await back.press();
    expect(find.byType(RoleSelectionScreen), findsOneWidget);
    expect(back.appClosed, isFalse);
    await back.press();
    expect(back.appClosed, isTrue);
  });

  testWidgets('Back during the closing animation does not close the app', (
    tester,
  ) async {
    final back = await startApp(tester, email: 'crew@test.com');
    tester
        .state<ScaffoldState>(
          find.descendant(
            of: find.byType(DailyRouteScreen),
            matching: find.byType(Scaffold),
          ),
        )
        .openDrawer();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 50));
    await back.press();
    expect(back.appClosed, isFalse);
    expect(find.byType(DailyRouteScreen), findsOneWidget);
  });
}
