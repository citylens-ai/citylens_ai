import 'package:material_ui/material_ui.dart';

import '../staff/first_password_screen.dart';
import '../staff/removed_account_screen.dart';
import 'app_user.dart';
import 'user_role.dart';
import '../ops_room/dashboard_screen.dart';
import '../shift_start/crew_home.dart';
import '../../widgets/language_menu_button.dart';
import 'chosen_role.dart';
import 'login_screen.dart';
import 'role_selection_screen.dart';
import '../report/new_report_screen.dart';
import '../../auth/auth_controller.dart';

/// The first route of the app ("/"). It shows the screen that fits the
/// login state, so no screen has to navigate after login or logout:
/// - still checking -> a loading indicator
/// - signed out -> S-1 Login, or S-0 while no role was picked on this device
///   (FR-70). Back on S-1 also leads to S-0.
/// - removed by the manager -> only a message (SF-21)
/// - a new worker -> a question about the first password, once (SF-20)
/// - signed in -> the home screen of the account's role (FR-3); for a worker
///   S-10, or S-2 during a shift (SF-26)
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  static Widget homeScreenFor(UserRole role) => switch (role) {
    UserRole.resident => const NewReportScreen(),
    UserRole.crew => const CrewHome(),
    UserRole.manager => const DashboardScreen(),
  };

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  /// Back was pressed on S-1. The last choice stays saved until another one
  /// is made, so a restart opens S-1 again.
  bool _choosing = false;

  void _choose(UserRole role) {
    setState(() => _choosing = false);
    chooseRole(role);
  }

  Widget _signedOut() => ValueListenableBuilder(
    valueListenable: chosenRole,
    builder: (context, role, _) {
      if (role == null || _choosing) {
        return RoleSelectionScreen(last: role, onChosen: _choose);
      }
      // S-0 and S-1 are not routes: both are "/". PopScope gives Back to us,
      // from the arrow and from the phone.
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          // An open language menu closes itself on the same Back.
          if (didPop || LanguageMenuButton.isMenuOpen) return;
          setState(() => _choosing = true);
        },
        child: LoginScreen(role: role),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    return switch (auth.status) {
      AuthStatus.loading => const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      ),
      AuthStatus.signedOut => _signedOut(),
      AuthStatus.signedIn => switch (auth.user!) {
        AppUser(active: false) => const RemovedAccountScreen(),
        AppUser(firstPassword: true) => const FirstPasswordScreen(),
        AppUser(:final role) => AuthGate.homeScreenFor(role),
      },
    };
  }
}
