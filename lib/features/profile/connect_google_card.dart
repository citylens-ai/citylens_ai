import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../widgets/notice_box.dart';
import '../auth/auth_fields.dart';
import '../auth/auth_layout.dart';
import '../auth/auth_repository.dart';
import '../auth/auth_validators.dart';
import '../google_sign_in/google_button.dart';
import 'profile_card.dart';

/// Connects a Google account to an account with a password (FR-72). Both ways
/// to sign in work afterwards. The password is asked first: without it, anyone
/// with an unlocked phone could connect their own Google account.
///
/// There is no way to disconnect: an account must never stay without a way to
/// sign in.
class ConnectGoogleCard extends StatefulWidget {
  const ConnectGoogleCard({super.key});

  @override
  State<ConnectGoogleCard> createState() => _ConnectGoogleCardState();
}

class _ConnectGoogleCardState extends State<ConnectGoogleCard> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _busy = false;
  AuthFailure? _failure;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    if (_busy) return;
    setState(() => _failure = null);
    if (!validateAndShowErrors(_formKey)) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await AuthScope.read(context).linkGoogle(currentPassword: _password.text);
      _password.clear();
    } on AuthException catch (e) {
      if (mounted) setState(() => _failure = e.failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (AuthScope.of(context).user?.hasGoogle ?? false) {
      return ProfileCard(
        title: l10n.connectGoogle,
        children: [
          NoticeBox(
            text: l10n.googleConnected,
            icon: Icons.check_circle_outline,
          ),
        ],
      );
    }
    return ProfileCard(
      title: l10n.connectGoogle,
      children: [
        Text(l10n.connectGoogleBody),
        const SizedBox(height: 16),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FieldTitle(l10n.currentPasswordLabel),
              PasswordField(
                controller: _password,
                onSubmitted: _connect,
                validator: (value) => validatePassword(
                  value ?? '',
                  checkLength: false,
                )?.message(l10n),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_failure != null) ...[
          AuthFailureNotice(_failure!),
          const SizedBox(height: 12),
        ],
        GoogleButton(
          label: l10n.connectGoogle,
          isLoading: _busy,
          onPressed: _connect,
        ),
      ],
    );
  }
}
