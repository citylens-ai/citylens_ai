import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/user_role.dart';
import '../routes.dart';
import '../theme.dart';
import '../widgets/app_logo.dart';
import '../widgets/demo_snack_bar.dart';
import '../widgets/language_menu_button.dart';

/// S-1: login with email + password (FR-1), and language choice (top corner).
/// Top: brand gradient with the logo. Bottom: a white rounded sheet
/// with the form.
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  /// Home screen of each role.
  static String _homeRouteFor(UserRole role) => switch (role) {
    UserRole.resident => AppRoutes.newReport,
    UserRole.crew => AppRoutes.dailyRoute,
    UserRole.manager => AppRoutes.dashboard,
  };

  /// Opens the role's home screen. pushReplacementNamed removes the login
  /// screen from the stack, so Back does not return here.
  void _enterAs(BuildContext context, UserRole role) {
    demoRole = role;
    Navigator.pushReplacementNamed(context, _homeRouteFor(role));
  }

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
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _BrandHeader(),
                      _LoginForm(onEnter: (role) => _enterAs(context, role)),
                    ],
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

/// The white sheet with the email / password fields and the demo buttons.
///
/// Stateful because it remembers whether the password is shown or hidden.
class _LoginForm extends StatefulWidget {
  const _LoginForm({required this.onEnter});

  final ValueChanged<UserRole> onEnter;

  @override
  State<_LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<_LoginForm> {
  bool _passwordHidden = true;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.emailLabel, style: textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [AutofillHints.email],
            autocorrect: false,
            textInputAction: TextInputAction.next,
            // Email addresses are always written left-to-right.
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              hintText: l10n.emailHint,
              prefixIcon: const Icon(Icons.email_outlined),
            ),
          ),
          const SizedBox(height: 16),
          Text(l10n.passwordLabel, style: textTheme.titleMedium),
          const SizedBox(height: 8),
          TextField(
            obscureText: _passwordHidden,
            autofillHints: const [AutofillHints.password],
            autocorrect: false,
            enableSuggestions: false,
            textInputAction: TextInputAction.done,
            textDirection: TextDirection.ltr,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _passwordHidden
                    ? l10n.showPassword
                    : l10n.hidePassword,
                icon: Icon(
                  _passwordHidden
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                // setState rebuilds the form with the new value.
                onPressed: () =>
                    setState(() => _passwordHidden = !_passwordHidden),
              ),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => showDemoSnackBar(context, l10n.demoNoBackend),
              child: Text(l10n.forgotPassword),
            ),
          ),
          const SizedBox(height: 4),
          // No real auth yet: every new account is a resident (PRD).
          ElevatedButton(
            onPressed: () => widget.onEnter(UserRole.resident),
            child: Text(l10n.login),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => showDemoSnackBar(context, l10n.demoNoBackend),
            child: Text(l10n.createAccount, textAlign: TextAlign.center),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.loginHomeHint,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 24),
          // TEMPORARY (prototype only): enter as any role without login.
          // TODO: Remove this section when real login is ready (M2).
          // The role must come from the account, never from user choice.
          _DemoRoleButtons(onRoleSelected: widget.onEnter),
        ],
      ),
    );
  }
}

/// TEMPORARY: "Demo: enter as" Resident / Crew / Manager,
/// in an amber-framed card with a "Demo" tag so nobody mistakes it for login.
class _DemoRoleButtons extends StatelessWidget {
  const _DemoRoleButtons({required this.onRoleSelected});

  final ValueChanged<UserRole> onRoleSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Card(
      color: appColors.aiBadge,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: appColors.amber, width: 1.5),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 2,
                  ),
                  decoration: ShapeDecoration(
                    color: appColors.navy,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    l10n.demoBadge,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: appColors.onNavy,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  l10n.demoEnterAs,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: appColors.onAiBadge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final role in UserRole.values)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: theme.colorScheme.surface,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        onPressed: () => onRoleSelected(role),
                        child: Text(
                          role.label(l10n),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
