import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../theme.dart';
import 'auth_layout.dart';
import 'role_look.dart';
import 'user_role.dart';

/// S-0: who is using the app (FR-70). Shown the first time, and again after
/// Back on the login screen. It only leads to the login screen and never sets
/// a role: the role always comes from the account.
class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key, required this.onChosen, this.last});

  final ValueChanged<UserRole> onChosen;

  /// The choice from before, marked on its card.
  final UserRole? last;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AuthLayout.plain(
      title: l10n.appName,
      subtitle: l10n.loginTagline,
      logoSize: 112,
      smallLogoSize: 72,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.chooseRole,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 12),
          for (final role in UserRole.values) ...[
            _RoleCard(
              role: role,
              isLast: role == last,
              onTap: () => onChosen(role),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.role,
    required this.isLast,
    required this.onTap,
  });

  final UserRole role;
  final bool isLast;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final theme = Theme.of(context);
    // One button for a screen reader, with both texts.
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isLast,
        child: Material(
          color: colors.surfaceCard,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: isLast
                ? BorderSide(color: colors.calmAccent, width: 2)
                : BorderSide(color: colors.cardBorder),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: colors.calmTint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(roleIcon(role), color: colors.onCalmTint),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          role.label(l10n),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          switch (role) {
                            UserRole.resident => l10n.roleResidentAbout,
                            UserRole.crew => l10n.roleCrewAbout,
                            UserRole.manager => l10n.roleManagerAbout,
                          },
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
