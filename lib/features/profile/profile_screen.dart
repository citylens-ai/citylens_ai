import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/plain_header.dart';
import '../appearance/appearance_button.dart';
import 'account_card.dart';
import 'change_password_card.dart';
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
                        EmailVerificationCard(),
                        SizedBox(height: 12),
                        ChangePasswordCard(),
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
