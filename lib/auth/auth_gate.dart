import 'package:material_ui/material_ui.dart';

import '../models/user_role.dart';
import '../screens/dashboard_screen.dart';
import '../screens/daily_route_screen.dart';
import '../screens/login_screen.dart';
import '../screens/new_report_screen.dart';
import 'auth_controller.dart';

/// The first route of the app ("/"). It shows the screen that fits the
/// login state, so no screen has to navigate after login or logout:
/// - still checking -> a loading indicator
/// - signed out -> S-1 Login
/// - signed in -> the home screen of the account's role (FR-3)
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  static Widget homeScreenFor(UserRole role) => switch (role) {
    UserRole.resident => const NewReportScreen(),
    UserRole.crew => const DailyRouteScreen(),
    UserRole.manager => const DashboardScreen(),
  };

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    return switch (auth.status) {
      AuthStatus.loading => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      AuthStatus.signedOut => const LoginScreen(),
      AuthStatus.signedIn => homeScreenFor(auth.user!.role),
    };
  }
}
