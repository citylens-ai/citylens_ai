import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../widgets/app_buttons.dart';
import '../auth/auth_fields.dart';
import '../auth/auth_layout.dart';
import '../auth/auth_repository.dart';
import '../auth/auth_validators.dart';
import 'profile_card.dart';

/// Change the password (FR-58). The passwords live only in the three fields:
/// they are never saved or logged (NFR-23).
class ChangePasswordCard extends StatefulWidget {
  const ChangePasswordCard({super.key});

  @override
  State<ChangePasswordCard> createState() => _ChangePasswordCardState();
}

class _ChangePasswordCardState extends State<ChangePasswordCard> {
  /// Replaced after a change: a new key makes new fields, hidden again.
  var _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _repeat = TextEditingController();

  // "Next" on the keyboard would go to the show / hide button of the field.
  final _newFocus = FocusNode();
  final _repeatFocus = FocusNode();

  bool _busy = false;
  AuthFailure? _failure;

  void _clear() {
    _current.clear();
    _new.clear();
    _repeat.clear();
  }

  @override
  void dispose() {
    _clear();
    _current.dispose();
    _new.dispose();
    _repeat.dispose();
    _newFocus.dispose();
    _repeatFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _failure = null);
    if (!validateAndShowErrors(_formKey)) return;

    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await AuthScope.read(
        context,
      ).changePassword(currentPassword: _current.text, newPassword: _new.text);
      if (!mounted) return;
      // Lets the password manager of the phone offer to update its copy.
      TextInput.finishAutofillContext();
      setState(() {
        _clear();
        _formKey = GlobalKey<FormState>();
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.passwordChanged)));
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
      title: l10n.changePasswordTitle,
      children: [
        AutofillGroup(
          // Leaving the screen must not offer to save a password that was
          // typed but never became the password of the account.
          onDisposeAction: AutofillContextAction.cancel,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FieldTitle(l10n.currentPasswordLabel),
                PasswordField(
                  controller: _current,
                  textInputAction: TextInputAction.next,
                  onSubmitted: _newFocus.requestFocus,
                  // Only "not empty": an old password is never blocked by a
                  // newer rule.
                  validator: (value) => validatePassword(
                    value ?? '',
                    checkLength: false,
                  )?.message(l10n),
                ),
                const SizedBox(height: 16),
                FieldTitle(l10n.newPasswordLabel),
                PasswordField(
                  controller: _new,
                  focusNode: _newFocus,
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
        Text(
          l10n.changePasswordNote,
          style: Theme.of(context).textTheme.bodyLarge
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        if (_failure != null) ...[
          AuthErrorBanner(_failure!.message(l10n)),
          const SizedBox(height: 12),
        ],
        PrimaryButton(
          label: l10n.changePasswordButton,
          isLoading: _busy,
          onPressed: _submit,
        ),
      ],
    );
  }
}
