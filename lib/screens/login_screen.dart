import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_repository.dart';
import '../auth/auth_validators.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/user_role.dart';
import '../routes.dart';
import '../theme.dart';
import '../widgets/app_logo.dart';

/// Page 1 (S-1) — Role-Aware Login Screen.
///
/// Adapts to [selectedRole]:
/// - Citizen (`UserRole.resident`): displays `"אין לך חשבון? הרשמה"` link.
/// - Worker (`UserRole.crew`) / Manager (`UserRole.manager`): hides Sign-Up and
///   shows an admin-provisioned staff note.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.selectedRole = UserRole.resident,
    this.onBack,
    this.onSignUpTap,
    this.onLoginSuccess,
    this.onThemeModeToggle,
    this.currentLanguageCode,
    this.useMockAuth = false,
    this.previewLoading = false,
    this.previewWrongCredentials = false,
    this.previewShowForgotPassword = false,
    this.previewGoogleLoading = false,
    this.previewGoogleError = false,
  });

  final UserRole selectedRole;
  final VoidCallback? onBack;
  final VoidCallback? onSignUpTap;
  // TODO(integration): connect mock login success to real Firebase Auth / AuthGate routing
  final VoidCallback? onLoginSuccess;
  // TODO(integration): connect theme mode toggle to persistent app settings
  final VoidCallback? onThemeModeToggle;
  final String? currentLanguageCode;

  /// When true (UI Sandbox), uses local mock state instead of AuthScope.
  final bool useMockAuth;
  final bool previewLoading;
  final bool previewWrongCredentials;
  final bool previewShowForgotPassword;
  final bool previewGoogleLoading;
  final bool previewGoogleError;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _busy = false;
  bool _googleBusy = false;
  bool _obscurePassword = true;
  String? _errorText;
  bool _openedPreviewDialog = false;

  @override
  void initState() {
    super.initState();
    _syncPreviewFlags();
  }

  @override
  void didUpdateWidget(covariant LoginScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.previewLoading != oldWidget.previewLoading ||
        widget.previewWrongCredentials != oldWidget.previewWrongCredentials ||
        widget.previewShowForgotPassword !=
            oldWidget.previewShowForgotPassword ||
        widget.previewGoogleLoading != oldWidget.previewGoogleLoading ||
        widget.previewGoogleError != oldWidget.previewGoogleError) {
      _openedPreviewDialog = false;
      _syncPreviewFlags();
    }
  }

  void _syncPreviewFlags() {
    _busy = widget.previewLoading;
    _googleBusy = widget.previewGoogleLoading;
    final lang = widget.currentLanguageCode ?? 'he';
    final copy = _LoginCopy.forLanguage(lang);
    _errorText = widget.previewWrongCredentials
        ? copy.wrongCredentials
        : widget.previewGoogleError
        ? copy.googleCancelledOrError
        : null;

    if (widget.previewShowForgotPassword && !_openedPreviewDialog) {
      _openedPreviewDialog = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showForgotPasswordDialog();
      });
    }
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _errorText = null);

    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _LoginCopy.forLanguage(lang);

    if (!_formKey.currentState!.validate()) return;

    if (widget.useMockAuth) {
      // TODO(integration): connect to AuthRepository / AuthGate
      setState(() => _busy = true);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      setState(() {
        _busy = false;
        if (_password.text.trim() == 'wrong') {
          _errorText = copy.wrongCredentials;
        } else {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(copy.mockLoginSuccess)),
            );
          widget.onLoginSuccess?.call();
        }
      });
      return;
    }

    setState(() => _busy = true);
    try {
      // TODO(integration): connect to AuthRepository / AuthGate
      await AuthScope.read(context).signIn(
        email: _email.text,
        password: _password.text,
        language: lang,
      );
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _errorText = l10n != null ? e.failure.message(l10n) : copy.wrongCredentials;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // TODO(integration): connect Google sign-in to Firebase Auth and enforce users/{uid}.role == 'resident' (do not allow staff roles via Google sign-in)
  Future<void> _signInWithGoogle() async {
    if (_busy || _googleBusy) return;
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _LoginCopy.forLanguage(lang);

    setState(() {
      _errorText = null;
      _googleBusy = true;
    });

    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() => _googleBusy = false);

    if (_email.text.trim().toLowerCase() == 'error') {
      setState(() => _errorText = copy.googleCancelledOrError);
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(copy.mockGoogleSuccess)),
      );
  }

  Future<void> _showForgotPasswordDialog() async {
    final colors = context.appColors;
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _LoginCopy.forLanguage(lang);
    final resetController = TextEditingController(text: _email.text.trim());
    final dialogFormKey = GlobalKey<FormState>();

    final sent = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: colors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: colors.cardBorder),
        ),
        title: Text(
          copy.forgotPasswordTitle,
          style: TextStyle(
            color: colors.primaryInk,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Form(
          key: dialogFormKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                copy.forgotPasswordSubtitle,
                style: TextStyle(fontSize: 14, color: colors.mutedText),
              ),
              const SizedBox(height: 14),
              Directionality(
                textDirection: TextDirection.ltr,
                child: TextFormField(
                  controller: resetController,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  decoration: InputDecoration(
                    hintText: 'name@example.com',
                    prefixIcon: Icon(
                      Icons.mail_outline_rounded,
                      color: colors.mutedText,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  validator: (v) =>
                      (v == null || !v.contains('@')) ? copy.invalidEmail : null,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(copy.cancel),
          ),
          FilledButton(
            onPressed: () {
              if (!dialogFormKey.currentState!.validate()) return;
              // TODO(integration): connect to AuthRepository.sendPasswordResetEmail
              Navigator.pop(dialogContext, true);
            },
            child: Text(copy.sendResetLink),
          ),
        ],
      ),
    );

    resetController.dispose();
    if (sent == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(copy.resetLinkSent)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _LoginCopy.forLanguage(lang);
    final isCitizen = widget.selectedRole == UserRole.resident;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight:
                    (constraints.maxHeight - 40).clamp(0, double.infinity),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Balanced top row: Back + Role Pill + Theme Toggle
                      Row(
                        children: [
                          _CircleHeaderButton(
                            icon: Icons.arrow_back_rounded,
                            tooltip: copy.backTooltip,
                            onPressed:
                                widget.onBack ??
                                () => Navigator.maybePop(context),
                          ),
                          const Spacer(),
                          _SelectedRolePill(
                            role: widget.selectedRole,
                            copy: copy,
                          ),
                          const Spacer(),
                          _CircleHeaderButton(
                            icon: isDark
                                ? Icons.light_mode_rounded
                                : Icons.dark_mode_rounded,
                            tooltip: isDark
                                ? 'Switch to Light Mode'
                                : 'Switch to Dark Mode',
                            onPressed: widget.onThemeModeToggle,
                            animateIconKey: ValueKey<bool>(isDark),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      const Center(child: AppLogo(size: 104)),
                      const SizedBox(height: 12),
                      Text(
                        copy.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: colors.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Soft 20 px Login Card
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: colors.surfaceCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: colors.cardBorder),
                        ),
                        child: AutofillGroup(
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  l10n?.emailLabel ?? copy.emailLabel,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: colors.primaryInk,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: TextFormField(
                                    controller: _email,
                                    enabled: !_busy,
                                    keyboardType: TextInputType.emailAddress,
                                    autofillHints: const [AutofillHints.email],
                                    textInputAction: TextInputAction.next,
                                    textDirection: TextDirection.ltr,
                                    decoration: InputDecoration(
                                      hintText: 'name@example.com',
                                      prefixIcon: Icon(
                                        Icons.mail_outline_rounded,
                                        color: colors.mutedText,
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    validator: (value) {
                                      if (l10n != null) {
                                        return validateEmail(
                                          value ?? '',
                                        )?.message(l10n);
                                      }
                                      return (value == null ||
                                              !value.contains('@'))
                                          ? copy.invalidEmail
                                          : null;
                                    },
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  l10n?.passwordLabel ?? copy.passwordLabel,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: colors.primaryInk,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: TextFormField(
                                    controller: _password,
                                    enabled: !_busy,
                                    obscureText: _obscurePassword,
                                    autofillHints: const [
                                      AutofillHints.password,
                                    ],
                                    textInputAction: TextInputAction.done,
                                    textDirection: TextDirection.ltr,
                                    onFieldSubmitted: (_) => _submit(),
                                    decoration: InputDecoration(
                                      hintText: '••••••••',
                                      prefixIcon: Icon(
                                        Icons.lock_outline_rounded,
                                        color: colors.mutedText,
                                      ),
                                      suffixIcon: IconButton(
                                        constraints: const BoxConstraints(
                                          minWidth: 48,
                                          minHeight: 48,
                                        ),
                                        tooltip: _obscurePassword
                                            ? copy.showPassword
                                            : copy.hidePassword,
                                        onPressed: () => setState(
                                          () => _obscurePassword =
                                              !_obscurePassword,
                                        ),
                                        icon: Icon(
                                          _obscurePassword
                                              ? Icons.visibility_outlined
                                              : Icons.visibility_off_outlined,
                                          color: colors.mutedText,
                                        ),
                                      ),
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    validator: (value) {
                                      if (l10n != null) {
                                        return validatePassword(
                                          value ?? '',
                                          checkLength: false,
                                        )?.message(l10n);
                                      }
                                      return (value == null || value.isEmpty)
                                          ? copy.emptyPassword
                                          : null;
                                    },
                                  ),
                                ),
                                Align(
                                  alignment: AlignmentDirectional.centerEnd,
                                  child: TextButton(
                                    style: TextButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                    ),
                                    onPressed: _busy
                                        ? null
                                        : _showForgotPasswordDialog,
                                    child: Text(
                                      l10n?.forgotPassword ??
                                          copy.forgotPassword,
                                    ),
                                  ),
                                ),
                                if (_errorText case final err?) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colors.urgentBadge,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: colors.urgentAccent,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.info_outline_rounded,
                                          size: 20,
                                          color: colors.onUrgentBadge,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            err,
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                              color: colors.onUrgentBadge,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                ],
                                SizedBox(
                                  height: 52,
                                  child: FilledButton(
                                    style: FilledButton.styleFrom(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    onPressed: (_busy || _googleBusy)
                                        ? null
                                        : _submit,
                                    child: _busy
                                        ? SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.5,
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.onPrimary,
                                            ),
                                          )
                                        : Text(l10n?.login ?? copy.loginCta),
                                  ),
                                ),
                                if (isCitizen) ...[
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Divider(
                                          height: 1,
                                          color: colors.cardBorder,
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        child: Text(
                                          copy.orDivider,
                                          style: TextStyle(
                                            fontSize: 13,
                                            color: colors.mutedText,
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        child: Divider(
                                          height: 1,
                                          color: colors.cardBorder,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  _GoogleSignInButton(
                                    label: copy.continueWithGoogle,
                                    isLoading: _googleBusy,
                                    disabled: _busy,
                                    onPressed: _signInWithGoogle,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Conditional Footer by Selected Role
                      if (isCitizen)
                        Center(
                          child: TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: (_busy || _googleBusy)
                                ? null
                                : (widget.onSignUpTap ??
                                      () {
                                        // TODO(integration): connect to S-11 SignUpScreen route
                                        Navigator.pushNamed(
                                          context,
                                          AppRoutes.signUp,
                                        );
                                      }),
                            child: Text(
                              copy.citizenSignUpLink,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: colors.primaryInk,
                              ),
                            ),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: colors.surfaceCard,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: colors.cardBorder),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                size: 18,
                                color: colors.mutedText,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  copy.staffProvisionedNote,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: colors.mutedText,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleHeaderButton extends StatelessWidget {
  const _CircleHeaderButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.animateIconKey,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final Key? animateIconKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.surfaceCard,
        shape: CircleBorder(side: BorderSide(color: colors.cardBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 44,
            height: 44,
            child: animateIconKey == null
                ? Icon(icon, size: 20, color: colors.primaryInk)
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Icon(
                      icon,
                      key: animateIconKey,
                      size: 20,
                      color: colors.primaryInk,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _SelectedRolePill extends StatelessWidget {
  const _SelectedRolePill({required this.role, required this.copy});

  final UserRole role;
  final _LoginCopy copy;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final (icon, label) = switch (role) {
      UserRole.resident => (Icons.person_outline_rounded, copy.citizenRole),
      UserRole.crew => (Icons.engineering_outlined, copy.workerRole),
      UserRole.manager => (Icons.bar_chart_rounded, copy.managerRole),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: ShapeDecoration(
        color: colors.calmTint,
        shape: StadiumBorder(side: BorderSide(color: colors.calmAccent)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: colors.onCalmTint),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: colors.onCalmTint,
            ),
          ),
        ],
      ),
    );
  }
}

class _GoogleSignInButton extends StatefulWidget {
  const _GoogleSignInButton({
    required this.label,
    required this.isLoading,
    required this.disabled,
    required this.onPressed,
  });

  final String label;
  final bool isLoading;
  final bool disabled;
  final VoidCallback onPressed;

  @override
  State<_GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends State<_GoogleSignInButton> {
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final canTap = !widget.isLoading && !widget.disabled;

    return AnimatedScale(
      scale: _isPressed && canTap ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: Material(
        color: colors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: canTap ? widget.onPressed : null,
          onTapDown: canTap ? (_) => setState(() => _isPressed = true) : null,
          onTapUp: (_) => setState(() => _isPressed = false),
          onTapCancel: () => setState(() => _isPressed = false),
          borderRadius: BorderRadius.circular(16),
          highlightColor: colors.calmTint.withValues(alpha: 0.4),
          splashColor: colors.calmAccent.withValues(alpha: 0.2),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: widget.isLoading
                  ? Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: colors.primaryInk,
                        ),
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(
                          width: 20,
                          height: 20,
                          child: CustomPaint(painter: _GoogleGMarkPainter()),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            widget.label,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: colors.primaryInk,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GoogleGMarkPainter extends CustomPainter {
  const _GoogleGMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.42;
    final stroke = size.width * 0.19;
    final rect = Rect.fromCircle(center: c, radius: r);

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Blue arc + horizontal bar
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.25, 1.35, false, paint);
    canvas.drawLine(
      Offset(c.dx, c.dy),
      Offset(c.dx + r + stroke * 0.45, c.dy),
      Paint()
        ..color = const Color(0xFF4285F4)
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round,
    );

    // Green arc (bottom-left)
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 1.05, 1.55, false, paint);

    // Yellow arc (left)
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.55, 1.05, false, paint);

    // Red arc (top)
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, 3.55, 1.95, false, paint);
  }

  @override
  bool shouldRepaint(_GoogleGMarkPainter oldDelegate) => false;
}

class _LoginCopy {
  const _LoginCopy({
    required this.backTooltip,
    required this.title,
    required this.citizenRole,
    required this.workerRole,
    required this.managerRole,
    required this.emailLabel,
    required this.passwordLabel,
    required this.forgotPassword,
    required this.loginCta,
    required this.citizenSignUpLink,
    required this.staffProvisionedNote,
    required this.wrongCredentials,
    required this.invalidEmail,
    required this.emptyPassword,
    required this.showPassword,
    required this.hidePassword,
    required this.forgotPasswordTitle,
    required this.forgotPasswordSubtitle,
    required this.cancel,
    required this.sendResetLink,
    required this.resetLinkSent,
    required this.mockLoginSuccess,
    required this.orDivider,
    required this.continueWithGoogle,
    required this.googleCancelledOrError,
    required this.mockGoogleSuccess,
  });

  final String backTooltip;
  final String title;
  final String citizenRole;
  final String workerRole;
  final String managerRole;
  final String emailLabel;
  final String passwordLabel;
  final String forgotPassword;
  final String loginCta;
  final String citizenSignUpLink;
  final String staffProvisionedNote;
  final String wrongCredentials;
  final String invalidEmail;
  final String emptyPassword;
  final String showPassword;
  final String hidePassword;
  final String forgotPasswordTitle;
  final String forgotPasswordSubtitle;
  final String cancel;
  final String sendResetLink;
  final String resetLinkSent;
  final String mockLoginSuccess;
  final String orDivider;
  final String continueWithGoogle;
  final String googleCancelledOrError;
  final String mockGoogleSuccess;

  static _LoginCopy forLanguage(String code) => switch (code) {
    'ar' => const _LoginCopy(
      backTooltip: 'رجوع',
      title: 'تسجيل الدخول',
      citizenRole: 'مواطن / مواطنة',
      workerRole: 'عامل / عاملة صيانة',
      managerRole: 'مدير / مديرة',
      emailLabel: 'البريد الإلكتروني',
      passwordLabel: 'كلمة المرور',
      forgotPassword: 'نسيت كلمة المرور؟',
      loginCta: 'دخول',
      citizenSignUpLink: 'ليس لديك حساب؟ إنشاء حساب',
      staffProvisionedNote: 'يتم إنشاء حسابات الطاقم والمديرين من قبل إدارة البلدة فقط',
      wrongCredentials: 'البريد الإلكتروني أو كلمة المرور غير صحيحة',
      invalidEmail: 'يرجى إدخال بريد إلكتروني صحيح',
      emptyPassword: 'يرجى إدخال كلمة المرور',
      showPassword: 'إظهار كلمة المرور',
      hidePassword: 'إخفاء كلمة المرور',
      forgotPasswordTitle: 'إعادة تعيين كلمة المرور',
      forgotPasswordSubtitle: 'أدخل بريدك الإلكتروني وسنرسل لك رابط إعادة التعيين.',
      cancel: 'إلغاء',
      sendResetLink: 'إرسال الرابط',
      resetLinkSent: 'تم إرسال رابط إعادة التعيين إلى بريدك الإلكتروني',
      mockLoginSuccess: 'تم تسجيل الدخول بنجاح (معاينة)',
      orDivider: 'أو',
      continueWithGoogle: 'المتابعة باستخدام Google',
      googleCancelledOrError: 'تم إلغاء تسجيل الدخول عبر Google أو تعذر إكماله',
      mockGoogleSuccess: 'تم التحقق عبر Google (معاينة — תושב/ת)',
    ),
    'en' => const _LoginCopy(
      backTooltip: 'Back',
      title: 'Log in',
      citizenRole: 'Citizen / Resident',
      workerRole: 'Worker / Crew',
      managerRole: 'Manager',
      emailLabel: 'Email',
      passwordLabel: 'Password',
      forgotPassword: 'Forgot password?',
      loginCta: 'Log in',
      citizenSignUpLink: "Don't have an account? Sign up",
      staffProvisionedNote: 'Staff and manager accounts are provisioned by municipality administrators only.',
      wrongCredentials: 'Incorrect email or password',
      invalidEmail: 'Enter a valid email address',
      emptyPassword: 'Enter your password',
      showPassword: 'Show password',
      hidePassword: 'Hide password',
      forgotPasswordTitle: 'Reset password',
      forgotPasswordSubtitle: 'Enter your email and we will send a password reset link.',
      cancel: 'Cancel',
      sendResetLink: 'Send link',
      resetLinkSent: 'A reset link has been sent to your email',
      mockLoginSuccess: 'Signed in (UI preview)',
      orDivider: 'or',
      continueWithGoogle: 'Continue with Google',
      googleCancelledOrError: 'Google sign-in was cancelled or could not be completed',
      mockGoogleSuccess: 'Signed in with Google (UI preview — Citizen)',
    ),
    _ => const _LoginCopy(
      backTooltip: 'חזרה',
      title: 'כניסה למערכת',
      citizenRole: 'תושב / תושבת',
      workerRole: 'עובד / עובדת תחזוקה',
      managerRole: 'מנהל / מנהלת',
      emailLabel: 'דוא"ל',
      passwordLabel: 'סיסמה',
      forgotPassword: 'שכחתי סיסמה',
      loginCta: 'כניסה',
      citizenSignUpLink: 'אין לך חשבון? הרשמה',
      staffProvisionedNote: 'חשבונות צוות ומנהלים נוצרים על ידי הנהלת היישוב בלבד',
      wrongCredentials: 'דוא"ל או סיסמה שגויים',
      invalidEmail: 'יש להזין כתובת דוא"ל תקינה',
      emptyPassword: 'יש להזין סיסמה',
      showPassword: 'הצג סיסמה',
      hidePassword: 'הסתר סיסמה',
      forgotPasswordTitle: 'איפוס סיסמה',
      forgotPasswordSubtitle: 'הזינו את כתובת הדוא"ל ונשלח אליכם קישור לאיפוס.',
      cancel: 'ביטול',
      sendResetLink: 'שליחת קישור',
      resetLinkSent: 'קישור לאיפוס סיסמה נשלח לדוא"ל שלך',
      mockLoginSuccess: 'התחברות הצליחה (תצוגה מקדימה)',
      orDivider: 'או',
      continueWithGoogle: 'המשך עם Google',
      googleCancelledOrError: 'הכניסה עם Google בוטלה או נכשלה, נסו שוב',
      mockGoogleSuccess: 'התחברות עם Google הצליחה (תצוגה מקדימה — תושב/ת)',
    ),
  };
}
