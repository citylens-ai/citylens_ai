import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../auth/auth_fields.dart';
import '../auth/auth_layout.dart';
import '../auth/auth_repository.dart';
import '../auth/auth_validators.dart';
import '../google_sign_in/google_button.dart';
import 'profile_card.dart';

/// Adds a password to an account that has only Google (FR-72), instead of
/// "change password". The user picks the Google account again first, which
/// protects an unlocked phone. Google keeps working, and when something fails
/// nothing was changed.
class AddPasswordCard extends StatefulWidget {
  const AddPasswordCard({super.key});

  @override
  State<AddPasswordCard> createState() => _AddPasswordCardState();
}

class _AddPasswordCardState extends State<AddPasswordCard> {
  final _formKey = GlobalKey<FormState>();
  final _new = TextEditingController();
  final _repeat = TextEditingController();
  final _repeatFocus = FocusNode();
  bool _busy = false;
  AuthFailure? _failure;

  @override
  void dispose() {
    _new.dispose();
    _repeat.dispose();
    _repeatFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _failure = null);
    if (!validateAndShowErrors(_formKey)) return;
    final messenger = ScaffoldMessenger.of(context);
    final added = AppLocalizations.of(context).passwordAdded;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await AuthScope.read(context).addPassword(newPassword: _new.text);
      TextInput.finishAutofillContext();
      // This card is already replaced by "change password".
      messenger.showSnackBar(SnackBar(content: Text(added)));
    } on AuthException catch (e) {
      if (mounted) setState(() => _failure = e.failure);
    } catch (_) {
      // Not logged: nothing about a password may reach the log (NFR-23).
      if (mounted) setState(() => _failure = AuthFailure.unknown);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ProfileCard(
      title: l10n.addPasswordTitle,
      children: [
        Text(l10n.addPasswordBody),
        const SizedBox(height: 16),
        AutofillGroup(
          onDisposeAction: AutofillContextAction.cancel,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FieldTitle(l10n.newPasswordLabel),
                PasswordField(
                  controller: _new,
                  isNewPassword: true,
                  textInputAction: TextInputAction.next,
                  onSubmitted: _repeatFocus.requestFocus,
                  helperText: l10n.passwordHelper(minPasswordLength),
                  validator: (value) =>
                      validatePassword(value ?? '')?.message(l10n),
                ),
                const SizedBox(height: 16),
                FieldTitle(l10n.repeatNewPasswordLabel),
                PasswordField(
                  controller: _repeat,
                  focusNode: _repeatFocus,
                  isNewPassword: true,
                  onSubmitted: _submit,
                  validator: (value) =>
                      value != _new.text ? l10n.passwordsDoNotMatch : null,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (_failure != null) ...[
          AuthFailureNotice(_failure!),
          const SizedBox(height: 12),
        ],
        GoogleButton(
          label: l10n.addPasswordButton,
          isLoading: _busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
