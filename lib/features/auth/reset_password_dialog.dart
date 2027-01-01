import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import 'auth_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../staff/staff_code.dart';
import '../staff/staff_login_field.dart';
import 'auth_fields.dart';

/// "Forgot password" (FR-1): asks for the email and sends a reset link.
/// Returns true when the link was sent.
Future<bool> showResetPasswordDialog(
  BuildContext context, {
  String initialEmail = '',
  bool isStaff = false,
}) async {
  final sent = await showDialog<bool>(
    context: context,
    builder: (_) =>
        _ResetPasswordDialog(initialEmail: initialEmail, isStaff: isStaff),
  );
  return sent ?? false;
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({
    required this.initialEmail,
    required this.isStaff,
  });

  final String initialEmail;

  /// The crew and the managers can also type a worker's code (SF-20).
  final bool isStaff;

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
    final code = widget.isStaff ? normalizeStaffCode(_email.text) : null;
    try {
      final auth = AuthScope.read(context);
      await (code == null
          ? auth.sendPasswordReset(email: _email.text)
          : auth.sendPasswordResetByCode(code: code));
      if (mounted) Navigator.pop(context, true);
    } on AuthException catch (e) {
      // For staff the answers of the server look the same (SF-20). Two are
      // errors: no connection, and a code that could not be looked up, for
      // example because the rules refused it. Both are the same for every
      // code, so they tell nothing about it, and no link was sent.
      final failed =
          e.failure == AuthFailure.network ||
          (code != null && e.failure == AuthFailure.unknown);
      if (widget.isStaff && !failed) {
        if (mounted) Navigator.pop(context, true);
      } else if (mounted) {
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
              Text(
                widget.isStaff ? l10n.staffResetBody : l10n.resetPasswordBody,
              ),
              const SizedBox(height: 16),
              if (widget.isStaff)
                StaffLoginField(
                  controller: _email,
                  textInputAction: TextInputAction.send,
                )
              else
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
