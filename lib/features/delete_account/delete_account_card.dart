import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../routes.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/notice_box.dart';
import '../auth/user_role.dart';
import '../profile/profile_card.dart';

/// The last card of S-12 (SF-25): a resident goes on to S-15, and the staff
/// read who closes their account (FR-63).
class DeleteAccountCard extends StatelessWidget {
  const DeleteAccountCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = AuthScope.of(context).user;
    // Null for a moment during logout.
    if (user == null) return const SizedBox.shrink();
    return ProfileCard(
      title: l10n.deleteAccountTitle,
      children: user.role == UserRole.resident
          ? [
              if (!user.profileExists) ...[
                NoticeBox(text: l10n.deletionUnfinished, needsAttention: true),
                const SizedBox(height: 16),
              ],
              SecondaryButton(
                label: l10n.deleteAccountOpen,
                icon: Icons.delete_outline,
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.deleteAccount),
              ),
            ]
          : [NoticeBox(text: l10n.staffAccountClosedByManagement)],
    );
  }
}
