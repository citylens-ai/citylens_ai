import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import 'user_role.dart';

/// The icon of each role on S-0 and on the login screen.
IconData roleIcon(UserRole role) => switch (role) {
  UserRole.resident => Icons.person_outline_rounded,
  UserRole.crew => Icons.engineering_outlined,
  UserRole.manager => Icons.bar_chart_rounded,
};

/// The role that was picked on S-0, on the login screen. Only a label: the
/// Back button leads to the choice.
class RolePill extends StatelessWidget {
  const RolePill(this.role, {super.key});

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: colors.calmTint,
        shape: StadiumBorder(side: BorderSide(color: colors.calmAccent)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(roleIcon(role), size: 20, color: colors.onCalmTint),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                role.label(AppLocalizations.of(context)),
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: colors.onCalmTint),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
