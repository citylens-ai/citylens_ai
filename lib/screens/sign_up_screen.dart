import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';
import '../auth/auth_repository.dart';
import '../auth/auth_validators.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../theme.dart';
import '../widgets/app_logo.dart';

/// Page 2 (S-11) — Citizen Sign-Up Screen (`/sign-up` | Citizen Role Only).
///
/// Matches the calm, minimal layout of S-0 and S-1:
/// - Symmetric top row: Back (to Citizen Login S-1), Citizen role pill, Theme toggle
/// - Theme-aware AppLogo + `"יצירת חשבון"` + `"פתיחת חשבון חדשה מיועדת לתושבים בלבד"`
/// - Soft 20 px card with forced-LTR Email, Password, Confirm Password,
///   inline error banner, `"יצירת חשבון"` primary CTA, `"או"` divider, and
///   Citizen-only `"המשך עם Google"` button
/// - Footer link `"כבר יש לך חשבון? כניסה"`
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({
    super.key,
    this.onBack,
    this.onLoginTap,
    this.onSignUpSuccess,
    this.onThemeModeToggle,
    this.currentLanguageCode,
    this.useMockAuth = false,
    this.previewValidationError = false,
    this.previewLoading = false,
    this.previewGoogleLoading = false,
    this.previewGoogleError = false,
    this.previewSuccess = false,
  });

  final VoidCallback? onBack;
  final VoidCallback? onLoginTap;
  // TODO(integration): connect sign-up success to AuthGate / S-6 NewReportScreen
  final VoidCallback? onSignUpSuccess;
  // TODO(integration): connect theme mode toggle to persistent app settings
  final VoidCallback? onThemeModeToggle;
  final String? currentLanguageCode;

  /// When true (UI Sandbox), uses local mock state instead of AuthScope.
  final bool useMockAuth;
  final bool previewValidationError;
  final bool previewLoading;
  final bool previewGoogleLoading;
  final bool previewGoogleError;
  final bool previewSuccess;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  bool _busy = false;
  bool _googleBusy = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  String? _errorText;
  bool _triggeredPreviewSuccess = false;

  @override
  void initState() {
    super.initState();
    _syncPreviewFlags();
  }

  @override
  void didUpdateWidget(covariant SignUpScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.previewValidationError != oldWidget.previewValidationError ||
        widget.previewLoading != oldWidget.previewLoading ||
        widget.previewGoogleLoading != oldWidget.previewGoogleLoading ||
        widget.previewGoogleError != oldWidget.previewGoogleError ||
        widget.previewSuccess != oldWidget.previewSuccess) {
      _triggeredPreviewSuccess = false;
      _syncPreviewFlags();
    }
  }

  void _syncPreviewFlags() {
    _busy = widget.previewLoading;
    _googleBusy = widget.previewGoogleLoading;
    final lang = widget.currentLanguageCode ?? 'he';
    final copy = _SignUpCopy.forLanguage(lang);

    _errorText = widget.previewValidationError
        ? copy.passwordMismatch
        : widget.previewGoogleError
        ? copy.googleCancelledOrError
        : null;

    if (widget.previewSuccess && !_triggeredPreviewSuccess) {
      _triggeredPreviewSuccess = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _notifySuccess();
      });
    }
  }

  void _notifySuccess() {
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _SignUpCopy.forLanguage(lang);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(copy.mockSuccess)));
    widget.onSignUpSuccess?.call();
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _googleBusy) return;
    setState(() => _errorText = null);

    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _SignUpCopy.forLanguage(lang);

    if (!_formKey.currentState!.validate()) {
      if (_password.text != _confirm.text) {
        setState(() => _errorText = copy.passwordMismatch);
      }
      return;
    }

    if (_password.text != _confirm.text) {
      setState(() => _errorText = copy.passwordMismatch);
      return;
    }

    if (widget.useMockAuth) {
      // TODO(integration): connect to AuthRepository.signUp (resident)
      setState(() => _busy = true);
      await Future<void>.delayed(const Duration(milliseconds: 700));
      if (!mounted) return;
      setState(() => _busy = false);
      _notifySuccess();
      return;
    }

    setState(() => _busy = true);
    try {
      await AuthScope.read(context).signUp(
        email: _email.text,
        password: _password.text,
        language: lang,
      );
    } on AuthException catch (e) {
      if (mounted) {
        setState(() {
          _errorText =
              l10n != null ? e.failure.message(l10n) : copy.genericSignUpError;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // TODO(integration): Google sign-in on Citizen UI is mocked in the UI sandbox and will connect to Firebase Auth + users/{uid}.role (resident) during integration without granting staff roles via Google sign-in.
  Future<void> _signUpWithGoogle() async {
    if (_busy || _googleBusy) return;
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _SignUpCopy.forLanguage(lang);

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
    _notifySuccess();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _SignUpCopy.forLanguage(lang);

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
                      // Symmetric Top Row: Back + Citizen Pill + Theme Toggle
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
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: ShapeDecoration(
                              color: colors.calmTint,
                              shape: StadiumBorder(
                                side: BorderSide(color: colors.calmAccent),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.person_outline_rounded,
                                  size: 17,
                                  color: colors.onCalmTint,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  copy.citizenRole,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: colors.onCalmTint,
                                  ),
                                ),
                              ],
                            ),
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
                      const SizedBox(height: 18),
                      const Center(child: AppLogo(size: 96)),
                      const SizedBox(height: 12),
                      Text(
                        l10n?.signUpTitle ?? copy.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: colors.primaryInk,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        copy.helperSubtitle,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          color: colors.mutedText,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Soft 20 px Sign-Up Card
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
                                    enabled: !_busy && !_googleBusy,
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
                                const SizedBox(height: 14),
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
                                    enabled: !_busy && !_googleBusy,
                                    obscureText: _obscurePassword,
                                    autofillHints: const [
                                      AutofillHints.newPassword,
                                    ],
                                    textInputAction: TextInputAction.next,
                                    textDirection: TextDirection.ltr,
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
                                        )?.message(l10n);
                                      }
                                      return (value == null || value.length < 6)
                                          ? copy.weakPassword
                                          : null;
                                    },
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  l10n?.confirmPasswordLabel ??
                                      copy.confirmPasswordLabel,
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
                                    controller: _confirm,
                                    enabled: !_busy && !_googleBusy,
                                    obscureText: _obscureConfirm,
                                    autofillHints: const [
                                      AutofillHints.newPassword,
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
                                        tooltip: _obscureConfirm
                                            ? copy.showPassword
                                            : copy.hidePassword,
                                        onPressed: () => setState(
                                          () => _obscureConfirm =
                                              !_obscureConfirm,
                                        ),
                                        icon: Icon(
                                          _obscureConfirm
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
                                      if (value == null || value.isEmpty) {
                                        return copy.emptyPassword;
                                      }
                                      if (value != _password.text) {
                                        return copy.passwordMismatch;
                                      }
                                      return null;
                                    },
                                  ),
                                ),
                                if (_errorText case final err?) ...[
                                  const SizedBox(height: 14),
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
                                ],
                                const SizedBox(height: 18),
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
                                        : Text(copy.signUpCta),
                                  ),
                                ),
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
                                _GoogleSignUpButton(
                                  label: copy.continueWithGoogle,
                                  isLoading: _googleBusy,
                                  disabled: _busy,
                                  onPressed: _signUpWithGoogle,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Center(
                        child: TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                          ),
                          onPressed: (_busy || _googleBusy)
                              ? null
                              : (widget.onLoginTap ??
                                    widget.onBack ??
                                    () => Navigator.maybePop(context)),
                          child: Text(
                            copy.alreadyHaveAccount,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: colors.primaryInk,
                            ),
                          ),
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

class _GoogleSignUpButton extends StatefulWidget {
  const _GoogleSignUpButton({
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
  State<_GoogleSignUpButton> createState() => _GoogleSignUpButtonState();
}

class _GoogleSignUpButtonState extends State<_GoogleSignUpButton> {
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

    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 1.05, 1.55, false, paint);

    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.55, 1.05, false, paint);

    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, 3.55, 1.95, false, paint);
  }

  @override
  bool shouldRepaint(_GoogleGMarkPainter oldDelegate) => false;
}

class _SignUpCopy {
  const _SignUpCopy({
    required this.backTooltip,
    required this.citizenRole,
    required this.title,
    required this.helperSubtitle,
    required this.emailLabel,
    required this.passwordLabel,
    required this.confirmPasswordLabel,
    required this.signUpCta,
    required this.orDivider,
    required this.continueWithGoogle,
    required this.alreadyHaveAccount,
    required this.invalidEmail,
    required this.weakPassword,
    required this.emptyPassword,
    required this.passwordMismatch,
    required this.showPassword,
    required this.hidePassword,
    required this.googleCancelledOrError,
    required this.genericSignUpError,
    required this.mockSuccess,
  });

  final String backTooltip;
  final String citizenRole;
  final String title;
  final String helperSubtitle;
  final String emailLabel;
  final String passwordLabel;
  final String confirmPasswordLabel;
  final String signUpCta;
  final String orDivider;
  final String continueWithGoogle;
  final String alreadyHaveAccount;
  final String invalidEmail;
  final String weakPassword;
  final String emptyPassword;
  final String passwordMismatch;
  final String showPassword;
  final String hidePassword;
  final String googleCancelledOrError;
  final String genericSignUpError;
  final String mockSuccess;

  static _SignUpCopy forLanguage(String code) => switch (code) {
    'ar' => const _SignUpCopy(
      backTooltip: 'رجوع',
      citizenRole: 'مواطن / مواطنة',
      title: 'إنشاء حساب',
      helperSubtitle: 'فتح حساب جديد مخصص للمواطنين فقط',
      emailLabel: 'البريد الإلكتروني',
      passwordLabel: 'كلمة المرور',
      confirmPasswordLabel: 'تأكيد كلمة المرور',
      signUpCta: 'إنشاء حساب',
      orDivider: 'أو',
      continueWithGoogle: 'المتابعة باستخدام Google',
      alreadyHaveAccount: 'لديك حساب بالفعل؟ تسجيل الدخول',
      invalidEmail: 'يرجى إدخال بريد إلكتروني صحيح',
      weakPassword: 'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل',
      emptyPassword: 'يرجى تأكيد كلمة المرور',
      passwordMismatch: 'كلمتا المرور غير متطابقتين',
      showPassword: 'إظهار كلمة المرور',
      hidePassword: 'إخفاء كلمة المرور',
      googleCancelledOrError: 'تم إلغاء التسجيل عبر Google أو تعذر إكماله',
      genericSignUpError: 'تعذر إنشاء الحساب، يرجى المحاولة مرة أخرى',
      mockSuccess: 'تم إنشاء الحساب بنجاح (معاينة ← S-6)',
    ),
    'en' => const _SignUpCopy(
      backTooltip: 'Back',
      citizenRole: 'Citizen / Resident',
      title: 'Create account',
      helperSubtitle: 'New account registration is for residents only',
      emailLabel: 'Email',
      passwordLabel: 'Password',
      confirmPasswordLabel: 'Confirm password',
      signUpCta: 'Create account',
      orDivider: 'or',
      continueWithGoogle: 'Continue with Google',
      alreadyHaveAccount: 'Already have an account? Log in',
      invalidEmail: 'Enter a valid email address',
      weakPassword: 'Password must be at least 6 characters',
      emptyPassword: 'Confirm your password',
      passwordMismatch: 'Passwords do not match',
      showPassword: 'Show password',
      hidePassword: 'Hide password',
      googleCancelledOrError: 'Google sign-up was cancelled or could not be completed',
      genericSignUpError: 'Could not create account, please try again',
      mockSuccess: 'Account created (UI preview → S-6 New Report)',
    ),
    _ => const _SignUpCopy(
      backTooltip: 'חזרה',
      citizenRole: 'תושב / תושבת',
      title: 'יצירת חשבון',
      helperSubtitle: 'פתיחת חשבון חדשה מיועדת לתושבים בלבד',
      emailLabel: 'דוא"ל',
      passwordLabel: 'סיסמה',
      confirmPasswordLabel: 'אימות סיסמה',
      signUpCta: 'יצירת חשבון',
      orDivider: 'או',
      continueWithGoogle: 'המשך עם Google',
      alreadyHaveAccount: 'כבר יש לך חשבון? כניסה',
      invalidEmail: 'יש להזין כתובת דוא"ל תקינה',
      weakPassword: 'הסיסמה חייבת להכיל לפחות 6 תווים',
      emptyPassword: 'יש לאמת את הסיסמה',
      passwordMismatch: 'הסיסמאות אינן תואמות',
      showPassword: 'הצג סיסמה',
      hidePassword: 'הסתר סיסמה',
      googleCancelledOrError: 'ההרשמה עם Google בוטלה או נכשלה, נסו שוב',
      genericSignUpError: 'לא ניתן ליצור חשבון כרגע, נסו שוב',
      mockSuccess: 'החשבון נוצר בהצלחה (תצוגה מקדימה ← S-6 דיווח חדש)',
    ),
  };
}
