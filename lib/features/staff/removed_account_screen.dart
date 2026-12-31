import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/message_card.dart';
import '../../widgets/plain_header.dart';
import '../appearance/appearance_button.dart';

/// What a removed worker sees instead of the crew screens (SF-21), from the
/// moment the phone hears about it. The security rules refuse the account.
class RemovedAccountScreen extends StatelessWidget {
  const RemovedAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Column(
        children: [
          PlainHeader(
            title: l10n.appName,
            leading: const SizedBox(width: 48),
            actions: const [
              AppearanceButton(),
              LanguageMenuButton(iconOnly: true),
            ],
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: MessageCard(
                  icon: Icons.person_off_outlined,
                  title: l10n.removedAccountTitle,
                  text: l10n.removedAccountText,
                  action: PrimaryButton(
                    label: l10n.logout,
                    onPressed: AuthScope.read(context).signOut,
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
