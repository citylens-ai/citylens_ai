import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import 'auth_repository.dart';
import 'auth_validators.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../routes.dart';
import '../../widgets/app_buttons.dart';
import 'auth_fields.dart';
import 'auth_layout.dart';
import '../../widgets/demo_snack_bar.dart';
import '../../widgets/notice_box.dart';
import '../google_sign_in/google_button.dart';
import '../session/session_notice.dart';
import '../staff/staff_code.dart';
import '../staff/staff_login_field.dart';
import 'remembered_email.dart';
import 'reset_password_dialog.dart';
import 'role_look.dart';
import 'user_role.dart';

/// S-1: login with email + password (FR-1), and language and light / dark
/// buttons at the top. The layout is shared with S-11: [AuthLayout].
///
/// [role] is what the user picked on S-0. It changes only what is shown here:
/// the login itself, its errors and the home screen are the same for every
/// role, so nobody can learn the role of an account before signing in. Back
/// leads to S-0 (see [AuthGate]).
///
/// This screen does not navigate after a successful login: [AuthGate]
/// sees the new user and shows the home screen of the account's role.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.role});

  final UserRole role;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // A GlobalKey gives access to the Form's state, to call validate().
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _busy = false;
  bool _googleBusy = false;
  bool _rememberMe = false;
  AuthFailure? _failure;

  /// The crew and the managers can also sign in with a worker's code (SF-20).
  bool get _isStaff => widget.role != UserRole.resident;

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
    // A saved code does not fit the field of a resident.
    if (!_isStaff && !email.contains('@')) return;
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
    if (_busy || _googleBusy) return;
    setState(() => _failure = null);
    if (!validateAndShowErrors(_formKey)) return;

    setState(() => _busy = true);
    // Read before the await: after a login this screen is already gone.
    final code = _isStaff ? normalizeStaffCode(_email.text) : null;
    final email = code == null
        ? normalizeEmail(_email.text)
        : formatStaffCode(code);
    final rememberMe = _rememberMe;
    try {
      final auth = AuthScope.read(context);
      final language = Localizations.localeOf(context).languageCode;
      await (code == null
          ? auth.signIn(
              email: _email.text,
              password: _password.text,
              language: language,
            )
          : auth.signInWithCode(
              code: code,
              password: _password.text,
              language: language,
            ));
      // Success: AuthGate replaces this screen with the role's home screen.
      await (rememberMe ? rememberEmail(email) : forgetEmail());
    } on AuthException catch (e) {
      if (mounted) setState(() => _failure = e.failure);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Does not touch the remembered email: it belongs to the password login.
  Future<void> _continueWithGoogle() async {
    if (_busy || _googleBusy) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _failure = null;
      _googleBusy = true;
    });
    try {
      await AuthScope.read(context).signInWithGoogle(
        language: Localizations.localeOf(context).languageCode,
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _failure = e.failure);
    } finally {
      if (mounted) setState(() => _googleBusy = false);
    }
  }

  Future<void> _forgotPassword() async {
    final l10n = AppLocalizations.of(context);
    final sent = await showResetPasswordDialog(
      context,
      initialEmail: _email.text,
      isStaff: _isStaff,
    );
    if (sent && mounted) {
      showDemoSnackBar(
        context,
        _isStaff ? l10n.staffResetSent : l10n.resetLinkSent,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return AuthLayout(
      title: l10n.appName,
      badge: RolePill(widget.role),
      footer: [
        if (widget.role != UserRole.resident) ...[
          NoticeBox(text: l10n.staffAccountsNote),
          const SizedBox(height: 8),
        ] else
          AuthFooterLink(
            label: l10n.createAccount,
            onPressed: _busy
                ? null
                : () => Navigator.pushNamed(context, AppRoutes.signUp),
          ),
        Text(
          l10n.loginHomeHint,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
      // AutofillGroup lets the password manager fill both fields together.
      form: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SessionNotice(),
              FieldTitle(_isStaff ? l10n.staffLoginLabel : l10n.emailLabel),
              if (_isStaff)
                StaffLoginField(controller: _email)
              else
                EmailField(controller: _email),
              const SizedBox(height: 12),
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
              CheckboxListTile(
                value: _rememberMe,
                onChanged: _busy
                    ? null
                    : (value) => setState(() => _rememberMe = value!),
                title: Text(l10n.rememberMe),
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                // 48 px high instead of 56.
                visualDensity: const VisualDensity(vertical: -2),
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: _busy ? null : _forgotPassword,
                  child: Text(l10n.forgotPassword),
                ),
              ),
              if (_failure != null) ...[
                if (_isStaff && _failure == AuthFailure.invalidCredentials)
                  AuthErrorBanner(l10n.staffLoginError)
                else
                  AuthFailureNotice(_failure!),
                const SizedBox(height: 12),
              ],
              PrimaryButton(
                label: l10n.login,
                isLoading: _busy,
                onPressed: _googleBusy ? null : _submit,
              ),
              if (widget.role == UserRole.resident &&
                  AuthScope.read(context).googleAvailable) ...[
                const SizedBox(height: 12),
                Text(l10n.or, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                GoogleButton(
                  label: l10n.continueWithGoogle,
                  isLoading: _googleBusy,
                  onPressed: _busy ? null : _continueWithGoogle,
                ),
                const SizedBox(height: 8),
                // Google can replace the password of an account whose email
                // was never verified, and the app cannot know it before.
                Text(l10n.googlePasswordHint, textAlign: TextAlign.center),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
