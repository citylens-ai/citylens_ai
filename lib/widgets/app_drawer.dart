import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/user_role.dart';
import '../routes.dart';
import '../theme.dart';
import 'app_logo.dart';

/// Side menu for the home screens: role screens and log out.
/// The language menu is in the AppBar, not here.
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

  /// Signs out, then clears every screen and opens "/" (AuthGate), which
  /// now shows S-1. Back cannot return into the app.
  Future<void> _logout(BuildContext context) async {
    final navigator = Navigator.of(context);
    await AuthScope.read(context).signOut();
    navigator.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Null for a moment during logout, before the screens are removed.
    final role = AuthScope.of(context).user?.role;

    return Drawer(
      child: ListView(
        // The header paints behind the status bar itself.
        padding: EdgeInsets.zero,
        children: [
          _DrawerHeader(role: role),
          const SizedBox(height: 8),
          if (role != null)
            for (final (icon, title, route) in _itemsFor(role, l10n))
              ListTile(
                leading: Icon(icon),
                title: Text(title),
                onTap: () => _openSection(context, route),
              ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(l10n.logout),
            onTap: () => _logout(context),
          ),
        ],
      ),
    );
  }
}

/// Gradient header: small logo, app name and the current role as a chip.
class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({required this.role});

  final UserRole? role;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final onBrand = theme.colorScheme.onPrimary;

    return DecoratedBox(
      decoration: BoxDecoration(gradient: context.appColors.brandGradient),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          16,
          MediaQuery.paddingOf(context).top + 16,
          16,
          16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppLogo(size: 56),
            const SizedBox(height: 12),
            Text(
              l10n.appName,
              style: theme.textTheme.titleLarge?.copyWith(color: onBrand),
            ),
            const SizedBox(height: 8),
            if (role case final role?)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: ShapeDecoration(
                  color: onBrand.withValues(alpha: 0.18),
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  role.label(l10n),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: onBrand,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
