import 'package:material_ui/material_ui.dart';

import 'auth_repository.dart';
import 'auth_validators.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../widgets/notice_box.dart';
import '../staff/staff_code.dart';

/// Title above a form field ("Email:"), in the style used on S-1.
class FieldTitle extends StatelessWidget {
  const FieldTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

/// Kept on the screen around the text when the keyboard opens: the title
/// above the field, and its error message (up to two lines) below.
const _roomAroundField = EdgeInsets.fromLTRB(20, 56, 20, 88);

/// Email input with its check. A [TextFormField] (not a plain TextField)
/// takes part in the surrounding [Form]: `Form.validate()` runs [validator]
/// on every field and shows the error text under it.
class EmailField extends StatelessWidget {
  const EmailField({
    super.key,
    required this.controller,
    this.textInputAction = TextInputAction.next,
    this.enabled = true,
    this.optional = false,
    this.sameAs,
    this.notThis,
  });

  final TextEditingController controller;
  final TextInputAction textInputAction;
  final bool enabled;

  /// True: an empty field is fine.
  final bool optional;

  /// The first field, when the email is typed twice.
  final ValueGetter<String>? sameAs;

  /// The address the account already has, when a new one is asked for.
  final String? notThis;

  String? _validate(AppLocalizations l10n, String input) {
    if (sameAs case final first?) {
      return normalizeEmail(input) == normalizeEmail(first())
          ? null
          : l10n.staffEmailsDiffer;
    }
    if (optional && input.trim().isEmpty) return null;
    if (normalizeEmail(input) == notThis) return l10n.sameEmail;
    // Nobody can receive a link there, and the app would hide the address.
    if (isHiddenEmail(normalizeEmail(input))) return l10n.emailInvalid;
    return validateEmail(input)?.message(l10n);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      controller: controller,
      enabled: enabled,
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.email],
      autocorrect: false,
      scrollPadding: _roomAroundField,
      textInputAction: textInputAction,
      // Email addresses are always written left-to-right.
      textDirection: TextDirection.ltr,
      decoration: InputDecoration(
        hintText: l10n.emailHint,
        prefixIcon: const Icon(Icons.email_outlined),
      ),
      validator: (value) => _validate(l10n, value ?? ''),
    );
  }
}

/// Password input with a show / hide button.
///
/// It is a StatefulWidget because it remembers one thing between builds:
/// whether the password is visible. `setState` changes that value and
/// rebuilds the field.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.validator,
    this.helperText,
    this.isNewPassword = false,
    this.textInputAction = TextInputAction.done,
    this.onSubmitted,
    this.focusNode,
  });

  final TextEditingController controller;
  final FormFieldValidator<String>? validator;
  final String? helperText;

  /// True on sign-up: the password manager may suggest a new password.
  final bool isNewPassword;
  final TextInputAction textInputAction;
  final VoidCallback? onSubmitted;
  final FocusNode? focusNode;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      controller: widget.controller,
      focusNode: widget.focusNode,
      obscureText: _hidden,
      autofillHints: [
        widget.isNewPassword
            ? AutofillHints.newPassword
            : AutofillHints.password,
      ],
      autocorrect: false,
      scrollPadding: _roomAroundField,
      enableSuggestions: false,
      textInputAction: widget.textInputAction,
      textDirection: TextDirection.ltr,
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
      decoration: InputDecoration(
        helperText: widget.helperText,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: _hidden ? l10n.showPassword : l10n.hidePassword,
          icon: Icon(
            _hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
      validator: widget.validator,
    );
  }
}

/// What the user sees after [failure]. Closing the Google choice is not an
/// error, so its message is calm.
class AuthFailureNotice extends StatelessWidget {
  const AuthFailureNotice(this.failure, {super.key});

  final AuthFailure failure;

  @override
  Widget build(BuildContext context) {
    final text = failure.message(AppLocalizations.of(context));
    return failure == AuthFailure.googleCancelled
        ? Semantics(liveRegion: true, child: NoticeBox(text: text))
        : AuthErrorBanner(text);
  }
}

/// A red message box for a failed login or sign-up (wrong password,
/// no internet...). `liveRegion` makes screen readers read it out.
class AuthErrorBanner extends StatelessWidget {
  const AuthErrorBanner(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: colors.onErrorContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: colors.onErrorContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A spinner sized to sit inside a button while a request runs.
class ButtonSpinner extends StatelessWidget {
  const ButtonSpinner({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.square(
    dimension: 20,
    child: CircularProgressIndicator(strokeWidth: 2.5),
  );
}
