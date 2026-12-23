import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import 'auth_repository.dart';
import 'auth_validators.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../routes.dart';
import '../../theme.dart';
import '../../widgets/app_logo.dart';
import 'auth_fields.dart';
import '../../widgets/demo_snack_bar.dart';
import '../../widgets/language_menu_button.dart';
import '../session/session_notice.dart';
import 'remembered_email.dart';
import 'reset_password_dialog.dart';

/// S-1: login with email + password (FR-1), and language choice (top corner).
/// Top: brand gradient with the logo. Bottom: a white rounded sheet
/// with the form.
///
/// This screen does not navigate after a successful login: [AuthGate]
/// sees the new user and shows the home screen of the account's role.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    // AnnotatedRegion tells the system to use light status-bar icons here,
    // because there is no AppBar and the gradient is dark.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        // White below the form sheet, down to the bottom of the screen.
        backgroundColor: colorScheme.surface,
        body: Stack(
          children: [
            ListView(
              padding: EdgeInsets.zero,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: context.appColors.brandGradient,
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [_BrandHeader(), _LoginForm()],
                  ),
                ),
              ],
            ),
            // Solid strip behind the status bar: scrolled content passes
            // under it instead of under the clock and battery icons.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.paddingOf(context).top,
              child: ColoredBox(color: colorScheme.primary),
            ),
          ],
        ),
      ),
    );
  }
}

/// Language button, logo, app name and tagline on the brand gradient.
/// Everything here scrolls together with the form.
class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  static const double _logoSize = 96;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final onBrand = theme.colorScheme.onPrimary;

    return Padding(
      // Leave room for the status bar (no AppBar on this screen).
      padding: EdgeInsets.fromLTRB(
        16,
        MediaQuery.paddingOf(context).top + 4,
        16,
        24,
      ),
      child: Column(
        children: [
          // No AppBar on S-1: the language menu sits in the top corner at the
          // physical right (Alignment.topRight, not the "start" side), and
          // scrolls with the header. IconTheme makes it white on the gradient.
          Align(
            alignment: Alignment.topRight,
            child: IconTheme(
              data: IconThemeData(color: onBrand),
              child: const LanguageMenuButton(),
            ),
          ),
          // A soft shadow and a thin white ring lift the logo off the
          // gradient (the logo has the same colors).
          DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_logoSize * 0.225),
              border: Border.all(color: onBrand.withValues(alpha: 0.35)),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.shadow.withValues(alpha: 0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const AppLogo(size: _logoSize),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.appName,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineMedium?.copyWith(
              color: onBrand,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.loginTagline,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(color: onBrand),
          ),
        ],
      ),
    );
  }
}

/// The white sheet with the email / password form.
class _LoginForm extends StatefulWidget {
  const _LoginForm();

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  // A GlobalKey gives access to the Form's state, to call validate().
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _busy = false;
  bool _rememberMe = false;
  AuthFailure? _failure;

  @override
  void initState() {
    super.initState();
    _fillRememberedEmail();
  }

  /// Fills the email saved by "Remember me", unless the user (or the password
  /// manager) already filled the field while it was loading.
  Future<void> _fillRememberedEmail() async {
    final email = await loadRememberedEmail();
    if (email == null || !mounted || _email.text.isNotEmpty) return;
    setState(() {
      _email.text = email;
      _rememberMe = true;
    });
  }

  @override
  void dispose() {
    // Controllers hold resources; free them when the widget goes away.
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _failure = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _busy = true);
    // Read before the await: after a login this screen is already gone.
    final email = normalizeEmail(_email.text);
    final rememberMe = _rememberMe;
    try {
      await AuthScope.read(context).signIn(
        email: _email.text,
        password: _password.text,
        language: Localizations.localeOf(context).languageCode,
      );
      // Success: AuthGate replaces this screen with the role's home screen.
      await (rememberMe ? rememberEmail(email) : forgetEmail());
    } on AuthException catch (e) {
      if (mounted) setState(() => _failure = e.failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final l10n = AppLocalizations.of(context);
    final sent = await showResetPasswordDialog(
      context,
      initialEmail: _email.text,
    );
    if (sent && mounted) showDemoSnackBar(context, l10n.resetLinkSent);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Container(
      // Bottom: keep the last buttons above the system navigation bar.
      padding: EdgeInsets.fromLTRB(
        24,
        28,
        24,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      // AutofillGroup lets the password manager fill both fields together.
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SessionNotice(),
              FieldTitle(l10n.emailLabel),
              EmailField(controller: _email),
              const SizedBox(height: 16),
              FieldTitle(l10n.passwordLabel),
              PasswordField(
                controller: _password,
                // On login only "not empty": the length rule is for sign-up.
                validator: (value) => validatePassword(
                  value ?? '',
                  checkLength: false,
                )?.message(l10n),
                onSubmitted: _submit,
              ),
              // The sheet has a background color, so the tile needs its own
              // transparent Material to show the touch effect.
              Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  value: _rememberMe,
                  onChanged: _busy
                      ? null
                      : (value) => setState(() => _rememberMe = value!),
                  title: Text(l10n.rememberMe),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: _busy ? null : _forgotPassword,
                  child: Text(l10n.forgotPassword),
                ),
              ),
              if (_failure != null) ...[
                AuthErrorBanner(_failure!.message(l10n)),
                const SizedBox(height: 12),
              ],
              ElevatedButton(
                onPressed: _busy ? null : _submit,
                child: _busy ? const ButtonSpinner() : Text(l10n.login),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: _busy
                    ? null
                    : () => Navigator.pushNamed(context, AppRoutes.signUp),
                child: Text(l10n.createAccount, textAlign: TextAlign.center),
              ),
              const SizedBox(height: 12),
              Text(
                l10n.loginHomeHint,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
