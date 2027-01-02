import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';
import '../data/app_services.dart';
import '../features/appearance/appearance_choices.dart';
import '../features/auth/route_access.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../features/auth/user_role.dart';
import '../routes.dart';
import '../theme.dart';
import 'app_logo.dart';

/// Side menu for the home screens: role screens, personal area, appearance and
/// log out.
/// The language menu is in the AppBar, not here.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  /// Menu entries per role: (icon, title, route).
  List<(IconData, String, String)> _itemsFor(
    UserRole role,
    AppLocalizations l10n, {
    required bool beforeShift,
  }) => switch (role) {
    UserRole.resident => [
      (Icons.add_a_photo, l10n.newReportTitle, AppRoutes.newReport),
      (Icons.list_alt, l10n.myReportsTitle, AppRoutes.myReports),
      (Icons.map_outlined, l10n.villageMapTitle, AppRoutes.villageMap),
    ],
    UserRole.crew => [
      // S-2 opens with the shift (SF-26).
      if (beforeShift)
        (Icons.assignment_outlined, l10n.shiftStartTitle, AppRoutes.shiftStart)
      else
        (Icons.route, l10n.dailyRouteTitle, AppRoutes.dailyRoute),
      (Icons.add_a_photo, l10n.newReportTitle, AppRoutes.newReport),
    ],
    UserRole.manager => [
      (Icons.dashboard, l10n.dashboardTitle, AppRoutes.dashboard),
      (Icons.route, l10n.dailyRouteTitle, AppRoutes.dailyRoute),
      (Icons.add_a_photo, l10n.newReportTitle, AppRoutes.newReport),
      (Icons.groups_outlined, l10n.staffTitle, AppRoutes.staff),
    ],
  };

  /// Opens a menu section. "/" (AuthGate) always stays at the bottom of the
  /// stack, so a sign-out or a role change can still replace what it shows.
  /// - The role's home screen is "/" itself: go back to it.
  /// - Any other section: one screen above "/", so Back returns home and
  ///   does not jump between menu sections.
  void _openSection(BuildContext context, String home, String route) {
    final navigator = Navigator.of(context);
    navigator.pop(); // close the drawer
    if (route == home) {
      navigator.popUntil((r) => r.isFirst);
    } else {
      navigator.pushNamedAndRemoveUntil(route, (r) => r.isFirst);
    }
  }

  /// Signs out. The app then closes every screen above "/" by itself, and
  /// AuthGate shows S-1 (see CityLensApp), so Back cannot return.
  Future<void> _logout(BuildContext context) async {
    final auth = AuthScope.read(context);
    if (!await _mayDeleteDrivePhotos(context) || !context.mounted) return;
    Navigator.pop(context); // close the drawer
    await auth.signOut();
  }

  /// Drive photos that nobody reviewed are deleted at the sign-out (FR-87), so
  /// the worker is asked first. True when there are none.
  Future<bool> _mayDeleteDrivePhotos(BuildContext context) async {
    final box = AppServices.of(context).drive?.findings;
    if (box == null) return true;
    // Right after the start of the app they are still being read.
    await box.ready;
    if (box.count == 0) return true;
    if (!context.mounted) return false;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext);
        return AlertDialog(
          scrollable: true,
          title: Text(l10n.logoutDeletesTitle),
          content: Text(l10n.logoutDeletesMessage(box.count)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.logoutAndDelete),
            ),
          ],
        );
      },
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Null for a moment during logout, before the screens are removed.
    final user = AuthScope.of(context).user;
    final role = user?.role;
    final shifts = AppServices.of(context).shifts;
    final beforeShift = shifts != null && shifts.active == null;

    // The drawer is not a route, and Flutter does not tell Android that it is
    // open, so on a home screen Back would close the app. While this PopScope
    // is on the screen, Android gives Back to Flutter, and we close the drawer.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Scaffold.of(context).closeDrawer();
      },
      child: Drawer(
        shape: RoundedRectangleBorder(
          side: BorderSide(color: context.appColors.cardBorder),
          borderRadius: const BorderRadiusDirectional.horizontal(
            end: Radius.circular(24),
          ),
        ),
        child: ListView(
          // The header paints behind the status bar itself.
          padding: EdgeInsets.zero,
          children: [
            _DrawerHeader(role: role, name: user?.name),
            const SizedBox(height: 8),
            if (role != null)
              for (final (icon, title, route) in [
                ..._itemsFor(role, l10n, beforeShift: beforeShift),
                (Icons.person_outline, l10n.profileTitle, AppRoutes.profile),
              ])
                ListTile(
                  minTileHeight: 52,
                  leading: Icon(icon),
                  title: Text(title),
                  onTap: () => _openSection(
                    context,
                    homeRouteFor(role, beforeShift: beforeShift),
                    route,
                  ),
                ),
            const Divider(),
            const AppearanceChoices(),
            const Divider(),
            ListTile(
              minTileHeight: 52,
              leading: const Icon(Icons.logout),
              title: Text(l10n.logout),
              onTap: () => _logout(context),
            ),
            // Open-Meteo's licence (CC BY 4.0) asks for this credit. Only crew
            // and manager devices load the forecast (SF-3, FR-40).
            if (role == UserRole.crew || role == UserRole.manager)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                child: Text(
                  l10n.weatherDataCredit,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Gradient header: small logo, app name, the user's name if there is one, and
/// the current role as a chip.
class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({required this.role, required this.name});

  final UserRole? role;
  final String? name;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;

    return DecoratedBox(
      decoration: BoxDecoration(gradient: colors.brandGradient),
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
            const AppLogo(size: 56, background: Brightness.dark),
            const SizedBox(height: 12),
            Text(
              l10n.appName,
              style: theme.textTheme.titleLarge?.copyWith(color: colors.onNavy),
            ),
            const SizedBox(height: 8),
            if (name case final name?) ...[
              Text(
                name,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colors.onNavy,
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (role case final role?)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: ShapeDecoration(
                  color: colors.calmTint,
                  shape: StadiumBorder(
                    side: BorderSide(color: colors.calmAccent),
                  ),
                ),
                child: Text(
                  role.label(l10n),
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onCalmTint,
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
