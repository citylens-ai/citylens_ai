import 'package:material_ui/material_ui.dart';

import 'l10n/app_localizations.dart';
import 'locale_controller.dart';
import 'routes.dart';
import 'screens/dashboard_screen.dart';
import 'screens/daily_route_screen.dart';
import 'screens/detections_review_screen.dart';
import 'screens/drive_mode_screen.dart';
import 'screens/login_screen.dart';
import 'screens/my_reports_screen.dart';
import 'screens/new_report_screen.dart';
import 'screens/task_details_screen.dart';
import 'theme.dart';

/// Root widget: theme, languages and the routes table.
class CityLensApp extends StatelessWidget {
  const CityLensApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Rebuilds MaterialApp every time the language changes.
    return ValueListenableBuilder<Locale>(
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
            AppRoutes.login: (context) => const LoginScreen(),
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
    );
  }
}
