import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/user_role.dart';
import '../routes.dart';
import 'language_toggle.dart';

/// Side menu for the home screens: role screens, language switch, log out.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  /// Menu entries per role: (icon, title, route).
  List<(IconData, String, String)> _itemsFor(
    UserRole role,
    AppLocalizations l10n,
  ) => switch (role) {
    UserRole.resident => [
      (Icons.add_a_photo, l10n.newReportTitle, AppRoutes.newReport),
      (Icons.list_alt, l10n.myReportsTitle, AppRoutes.myReports),
    ],
    UserRole.crew => [
      (Icons.route, l10n.dailyRouteTitle, AppRoutes.dailyRoute),
    ],
    UserRole.manager => [
      (Icons.dashboard, l10n.dashboardTitle, AppRoutes.dashboard),
      (Icons.route, l10n.dailyRouteTitle, AppRoutes.dailyRoute),
    ],
  };

  /// Opens a top-level screen and clears the back stack,
  /// so Back does not jump between menu sections.
  void _openSection(BuildContext context, String route) {
    Navigator.pop(context); // close the drawer
    Navigator.pushNamedAndRemoveUntil(context, route, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    return Drawer(
      child: SafeArea(
        child: ListView(
          children: [
            ListTile(
              title: Text(l10n.appName, style: textTheme.titleLarge),
              subtitle: Text(demoRole.label(l10n)),
            ),
            const Divider(),
            for (final (icon, title, route) in _itemsFor(demoRole, l10n))
              ListTile(
                leading: Icon(icon),
                title: Text(title),
                onTap: () => _openSection(context, route),
              ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.language),
              title: Text(l10n.menuLanguage),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16),
              child: LanguageToggle(),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: Text(l10n.logout),
              // Remove every screen so Back cannot return into the app.
              onTap: () => Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.login,
                (_) => false,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
