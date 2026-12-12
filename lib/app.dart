import 'package:material_ui/material_ui.dart';

import 'auth/auth_controller.dart';
import 'auth/auth_gate.dart';
import 'auth/auth_repository.dart';
import 'l10n/app_localizations.dart';
import 'locale_controller.dart';
import 'routes.dart';
import 'screens/dashboard_screen.dart';
import 'screens/daily_route_screen.dart';
import 'screens/detections_review_screen.dart';
import 'screens/drive_mode_screen.dart';
import 'screens/my_reports_screen.dart';
import 'screens/new_report_screen.dart';
import 'screens/sign_up_screen.dart';
import 'screens/task_details_screen.dart';
import 'theme.dart';

/// Root widget: login state, theme, languages and the routes table.
///
/// The [AuthRepository] comes from outside: main.dart passes the Firebase
/// one, tests pass a fake one.
class CityLensApp extends StatefulWidget {
  const CityLensApp({super.key, required this.authRepository});

  final AuthRepository authRepository;

  @override
  State<CityLensApp> createState() => _CityLensAppState();
}

class _CityLensAppState extends State<CityLensApp> {
  // Created once for the whole life of the app.
  late final AuthController _auth = AuthController(widget.authRepository);

  @override
  void dispose() {
    _auth.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // AuthScope is above MaterialApp, so every route can read the user.
    return AuthScope(
      controller: _auth,
      // Rebuilds MaterialApp every time the language changes.
      child: ValueListenableBuilder<Locale>(
        valueListenable: appLocale,
        builder: (context, locale, _) {
          return MaterialApp(
            onGenerateTitle: (context) => AppLocalizations.of(context).appName,
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(),
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate, // our texts from the .arb files
              // Built-in texts and RTL for Material, Cupertino and widgets.
              // In Flutter 3.50 they come from material_ui.
              ...GlobalMaterialLocalizations.delegates,
            ],
            initialRoute: AppRoutes.login,
            routes: {
              AppRoutes.login: (context) => const AuthGate(),
              AppRoutes.signUp: (context) => const SignUpScreen(),
              AppRoutes.dailyRoute: (context) => const DailyRouteScreen(),
              AppRoutes.driveMode: (context) => const DriveModeScreen(),
              AppRoutes.detectionsReview: (context) =>
                  const DetectionsReviewScreen(),
              AppRoutes.taskDetails: (context) => const TaskDetailsScreen(),
              AppRoutes.newReport: (context) => const NewReportScreen(),
              AppRoutes.myReports: (context) => const MyReportsScreen(),
              AppRoutes.dashboard: (context) => const DashboardScreen(),
            },
          );
        },
      ),
    );
  }
}
