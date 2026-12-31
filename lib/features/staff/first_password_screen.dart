import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/plain_header.dart';
import '../appearance/appearance_button.dart';
import '../profile/change_password_card.dart';

/// Before the home screen of a new worker (SF-20): recommends another password
/// than the one the manager saw. Keeping it is allowed. AuthGate shows this
/// until the worker chooses once, on any phone.
class FirstPasswordScreen extends StatefulWidget {
  const FirstPasswordScreen({super.key});

  @override
  State<FirstPasswordScreen> createState() => _FirstPasswordScreenState();
}

class _FirstPasswordScreenState extends State<FirstPasswordScreen> {
  bool _changing = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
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
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: Center(
                  child: SizedBox(
                    width: 440,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            l10n.firstPasswordTitle,
                            style: text.headlineSmall,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(l10n.firstPasswordText, style: text.bodyLarge),
                        const SizedBox(height: 24),
                        // A changed password also answers the message, and
                        // AuthGate opens the home screen.
                        if (_changing)
                          const ChangePasswordCard()
                        else
                          PrimaryButton(
                            label: l10n.firstPasswordChange,
                            onPressed: () => setState(() => _changing = true),
                          ),
                        const SizedBox(height: 12),
                        SecondaryButton(
                          label: l10n.firstPasswordKeep,
                          onPressed: AuthScope.read(context)
                              .finishFirstPassword,
                        ),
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
