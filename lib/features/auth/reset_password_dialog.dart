import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import 'auth_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import 'auth_fields.dart';

/// "Forgot password" (FR-1): asks for the email and sends a reset link.
/// Returns true when the link was sent.
Future<bool> showResetPasswordDialog(
  BuildContext context, {
  String initialEmail = '',
}) async {
  final sent = await showDialog<bool>(
    context: context,
    builder: (_) => _ResetPasswordDialog(initialEmail: initialEmail),
  );
  return sent ?? false;
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  bool _busy = false;
  AuthFailure? _failure;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      await AuthScope.read(context).sendPasswordReset(email: _email.text);
      if (mounted) Navigator.pop(context, true);
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _failure = e.failure;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.resetPasswordTitle),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.resetPasswordBody),
              const SizedBox(height: 16),
              EmailField(
                controller: _email,
                textInputAction: TextInputAction.send,
              ),
              if (_failure != null) ...[
                const SizedBox(height: 12),
                AuthErrorBanner(_failure!.message(l10n)),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          // The theme's buttons fill the width; here two stand side by side.
          style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          onPressed: _busy ? null : _send,
          child: _busy ? const ButtonSpinner() : Text(l10n.sendResetLink),
        ),
      ],
    );
  }
}
