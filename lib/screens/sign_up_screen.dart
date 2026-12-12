import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_repository.dart';
import '../auth/auth_validators.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../widgets/auth_fields.dart';
import '../widgets/gradient_app_bar.dart';
import '../widgets/language_menu_button.dart';

/// Sign-up, opened from S-1 (FR-1). Every new account is a resident.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _busy = false;
  AuthFailure? _failure;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _failure = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);
    try {
      // On success the new user is signed in, and the app closes this
      // screen by itself: AuthGate at "/" shows the resident home screen.
      await AuthScope.read(context)
          .signUp(
            email: _email.text,
            password: _password.text,
            // The new account starts in the language chosen on this screen.
            language: Localizations.localeOf(context).languageCode,
          );
    } on AuthException catch (e) {
      if (mounted) setState(() => _failure = e.failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: GradientAppBar(
        title: Text(l10n.signUpTitle),
        actions: const [LanguageMenuButton()],
      ),
      body: AutofillGroup(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                l10n.signUpIntro,
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              FieldTitle(l10n.emailLabel),
              EmailField(controller: _email),
              const SizedBox(height: 16),
              FieldTitle(l10n.passwordLabel),
              PasswordField(
                controller: _password,
                isNewPassword: true,
                textInputAction: TextInputAction.next,
                helperText: l10n.passwordHelper(minPasswordLength),
                validator: (value) =>
                    validatePassword(value ?? '')?.message(l10n),
              ),
              const SizedBox(height: 16),
              FieldTitle(l10n.confirmPasswordLabel),
              PasswordField(
                controller: _confirm,
                isNewPassword: true,
                onSubmitted: _submit,
                validator: (value) =>
                    value != _password.text ? l10n.passwordsDoNotMatch : null,
              ),
              const SizedBox(height: 24),
              if (_failure != null) ...[
                AuthErrorBanner(_failure!.message(l10n)),
                const SizedBox(height: 12),
              ],
              ElevatedButton(
                onPressed: _busy ? null : _submit,
                child: _busy ? const ButtonSpinner() : Text(l10n.signUpButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
