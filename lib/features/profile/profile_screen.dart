import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/plain_header.dart';
import '../appearance/appearance_button.dart';
import '../../auth/auth_controller.dart';
import '../auth/user_role.dart';
import '../delete_account/delete_account_card.dart';
import 'account_card.dart';
import 'add_password_card.dart';
import 'change_email_card.dart';
import 'change_password_card.dart';
import 'connect_google_card.dart';
import 'email_verification_card.dart';

/// S-12: the personal area (SF-7), for every role. Opened from the side menu.
/// Sign-out and the full appearance choice stay in the side menu.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          PlainHeader(
            title: AppLocalizations.of(context).profileTitle,
            leading: const BackButton(),
            actions: const [
              AppearanceButton(),
              LanguageMenuButton(iconOnly: true),
            ],
          ),
          // A Column and not a lazy ListView: text that was typed in a card
          // must not be dropped when the card is scrolled away.
          const Expanded(
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Center(
                  child: SizedBox(
                    width: 440,
                    child: Column(
                      children: [
                        AccountCard(),
                        SizedBox(height: 12),
                        _EmailCards(),
                        _SignInMethods(),
                        SizedBox(height: 12),
                        DeleteAccountCard(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Only a real address can be verified. A worker with a code can also add or
/// change it (SF-20).
class _EmailCards extends StatelessWidget {
  const _EmailCards();

  @override
  Widget build(BuildContext context) {
    final user = AuthScope.of(context).user;
    final hasEmail = user?.hasEmail ?? true;
    final hasCode = user?.staffCode != null;
    return Column(
      children: [
        if (hasEmail) const EmailVerificationCard(),
        if (hasEmail && hasCode) const SizedBox(height: 12),
        if (hasCode) const ChangeEmailCard(),
      ],
    );
  }
}

/// The cards about the password and Google, for what this account has and
/// what this build can do.
class _SignInMethods extends StatelessWidget {
  const _SignInMethods();

  @override
  Widget build(BuildContext context) {
    final auth = AuthScope.of(context);
    final user = auth.user;
    // Null for a moment during logout.
    final hasPassword = user?.hasPassword ?? true;
    final google = auth.googleAvailable;
    // The crew and the managers stay with a password only (SF-18). A Google
    // account that is connected anyway is shown.
    final canConnect =
        user?.role == UserRole.resident || (user?.hasGoogle ?? false);
    return Column(
      children: [
        for (final card in [
          if (hasPassword)
            const ChangePasswordCard()
          else if (google)
            const AddPasswordCard(),
          if (hasPassword && google && canConnect) const ConnectGoogleCard(),
        ]) ...[const SizedBox(height: 12), card],
      ],
    );
  }
}
