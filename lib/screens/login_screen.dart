import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/user_role.dart';
import '../routes.dart';
import '../widgets/demo_snack_bar.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/placeholder_box.dart';

/// S-1: login with phone + one-time code, and language choice (top corner).
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  /// Home screen of each role.
  static String _homeRouteFor(UserRole role) => switch (role) {
    UserRole.resident => AppRoutes.newReport,
    UserRole.crew => AppRoutes.dailyRoute,
    UserRole.manager => AppRoutes.dashboard,
  };

  /// Opens the role's home screen. pushReplacementNamed removes the login
  /// screen from the stack, so Back does not return here.
  void _enterAs(BuildContext context, UserRole role) {
    demoRole = role;
    Navigator.pushReplacementNamed(context, _homeRouteFor(role));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            ListView(
              // Extra top space so the language button does not cover the logo.
              padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
              children: [
                PlaceholderBox(
                  label: l10n.logo,
                  icon: Icons.location_city,
                  minHeight: 120,
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.appName,
                  textAlign: TextAlign.center,
                  style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 24),
                Text(l10n.phoneLabel, style: textTheme.bodyLarge),
                const SizedBox(height: 8),
                TextField(
                  keyboardType: TextInputType.phone,
                  // Phone numbers are always written left-to-right.
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(hintText: l10n.phoneHint),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () =>
                      showDemoSnackBar(context, l10n.demoNoBackend),
                  child: Text(l10n.sendCode),
                ),
                const SizedBox(height: 24),
                Text(l10n.otpLabel, style: textTheme.bodyLarge),
                const SizedBox(height: 8),
                TextField(
                  keyboardType: TextInputType.number,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  maxLength: 6,
                  decoration: InputDecoration(
                    hintText: l10n.otpHint,
                    counterText: '',
                  ),
                ),
                const SizedBox(height: 12),
                // No real auth yet: every new account is a resident (PRD).
                ElevatedButton(
                  onPressed: () => _enterAs(context, UserRole.resident),
                  child: Text(l10n.login),
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.loginHomeHint,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                // TEMPORARY (prototype only): enter as any role without login.
                // TODO: Remove this section when Firebase phone auth is ready (M2).
                // The role must come from the account, never from user choice.
                _DemoRoleButtons(
                  onRoleSelected: (role) => _enterAs(context, role),
                ),
              ],
            ),
            // No AppBar on S-1: the language menu sits in the top corner at
            // the physical right (Positioned.right, not the "start" side).
            const Positioned(top: 4, right: 8, child: LanguageMenuButton()),
          ],
        ),
      ),
    );
  }
}

/// TEMPORARY: "Demo: enter as" Resident / Crew / Manager.
class _DemoRoleButtons extends StatelessWidget {
  const _DemoRoleButtons({required this.onRoleSelected});

  final ValueChanged<UserRole> onRoleSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.demoEnterAs, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final role in UserRole.values)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: OutlinedButton(
                        onPressed: () => onRoleSelected(role),
                        child: Text(role.label(l10n)),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
