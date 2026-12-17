import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';
import '../auth/route_access.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/user_role.dart';
import '../routes.dart';
import '../theme.dart';
import 'app_logo.dart';

/// Role-aware side menu showing logo, role badge, allowed screens only,
/// sign-out button, and weather credit for crew/manager.
class AppDrawer extends StatelessWidget {
  const AppDrawer({
    super.key,
    this.previewRole,
    this.onPreviewNavigate,
    this.onPreviewSignOut,
  });

  /// Optional role override for the standalone UI Sandbox.
  final UserRole? previewRole;
  final ValueChanged<String>? onPreviewNavigate;
  final VoidCallback? onPreviewSignOut;

  /// Menu entries per role: (icon, title, route).
  List<(IconData, String, String)> _itemsFor(
    UserRole role,
    AppLocalizations? l10n,
  ) => switch (role) {
    UserRole.resident => [
      (
        Icons.add_a_photo,
        l10n?.newReportTitle ?? 'דיווח חדש',
        AppRoutes.newReport,
      ),
      (
        Icons.list_alt,
        l10n?.myReportsTitle ?? 'הדיווחים שלי',
        AppRoutes.myReports,
      ),
    ],
    UserRole.crew => [
      (
        Icons.route,
        l10n?.dailyRouteTitle ?? 'מסלול יומי',
        AppRoutes.dailyRoute,
      ),
    ],
    UserRole.manager => [
      (
        Icons.dashboard,
        l10n?.dashboardTitle ?? 'חדר מצב',
        AppRoutes.dashboard,
      ),
      (
        Icons.route,
        l10n?.dailyRouteTitle ?? 'מסלול יומי',
        AppRoutes.dailyRoute,
      ),
    ],
  };

  void _openSection(BuildContext context, UserRole role, String route) {
    final navigator = Navigator.of(context);
    navigator.pop();
    if (onPreviewNavigate != null) {
      onPreviewNavigate!(route);
      return;
    }
    if (route == homeRouteFor(role)) {
      navigator.popUntil((r) => r.isFirst);
    } else {
      navigator.pushNamedAndRemoveUntil(route, (r) => r.isFirst);
    }
  }

  Future<void> _logout(BuildContext context) async {
    if (onPreviewSignOut != null) {
      Navigator.pop(context);
      onPreviewSignOut!();
      return;
    }
    final auth = AuthScope.read(context);
    Navigator.pop(context);
    await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final role = previewRole ?? AuthScope.of(context).user?.role;
    final colors = context.appColors;

    return Drawer(
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadiusDirectional.horizontal(
          end: Radius.circular(24),
        ),
      ),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          _DrawerHeader(role: role),
          const SizedBox(height: 8),
          if (role != null)
            for (final (icon, title, route) in _itemsFor(role, l10n))
              ListTile(
                minTileHeight: 52,
                leading: Icon(icon),
                title: Text(title),
                onTap: () => _openSection(context, role, route),
              ),
          Divider(color: colors.cardBorder),
          ListTile(
            minTileHeight: 52,
            leading: Icon(Icons.logout, color: colors.urgentAccent),
            title: Text(l10n?.logout ?? 'התנתקות'),
            onTap: () => _logout(context),
          ),
          // Open-Meteo's licence (CC BY 4.0) asks for this credit. Only crew
          // and manager devices load the forecast (SF-3, FR-40).
          if (role == UserRole.crew || role == UserRole.manager)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              child: Text(
                l10n?.weatherDataCredit ?? 'Weather data by Open-Meteo.com',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
        ],
      ),
    );
  }
}

class _DrawerHeader extends StatelessWidget {
  const _DrawerHeader({required this.role});

  final UserRole? role;

  static String _fallbackRoleLabel(UserRole role) => switch (role) {
    UserRole.resident => 'תושב/ת',
    UserRole.crew => 'עובד/ת תחזוקה',
    UserRole.manager => 'מנהל/ת',
  };

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final theme = Theme.of(context);
    final colors = context.appColors;

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: colors.brandGradient,
        borderRadius: const BorderRadiusDirectional.only(
          topEnd: Radius.circular(24),
        ),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          16,
          MediaQuery.paddingOf(context).top + 20,
          16,
          20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AppLogo(size: 56),
            const SizedBox(height: 12),
            Text(
              l10n?.appName ?? 'CityLens AI',
              style: theme.textTheme.titleLarge?.copyWith(color: colors.onNavy),
            ),
            const SizedBox(height: 8),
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
                  l10n != null ? role.label(l10n) : _fallbackRoleLabel(role),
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
