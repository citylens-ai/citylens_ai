import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/round_surface.dart';
import '../appearance/appearance_button.dart';

/// The shared layout of S-0, S-1 and S-11: a calm plain background, round
/// buttons at the top, a logo with a title, and the form in a rounded card
/// (S-0 has its own cards: [AuthLayout.plain]). Colors come from the theme.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    this.subtitle,
    this.badge,
    required Widget form,
    required this.footer,
    this.logoSize = 65,
  }) : body = form,
       bodyInCard = true,
       smallLogoSize = 48,
       showBack = true;

  /// S-0: the first screen, without a card around [body] and without Back.
  const AuthLayout.plain({
    super.key,
    required this.title,
    this.subtitle,
    required this.body,
    required this.logoSize,
    required this.smallLogoSize,
  }) : badge = null,
       bodyInCard = false,
       footer = const [],
       showBack = false;

  final String title;
  final String? subtitle;

  /// Under the title, instead of or after [subtitle].
  final Widget? badge;

  final Widget body;
  final bool bodyInCard;

  /// Under the card.
  final List<Widget> footer;
  final double logoSize;

  /// The size of the logo on a small phone.
  final double smallLogoSize;

  final bool showBack;

  /// Below this screen height (in logical pixels) everything is tighter, so
  /// both fields and the login button of S-1 fit without scrolling.
  static const double _smallScreenHeight = 700;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The size of the whole screen. It stays the same when the keyboard
    // opens, so nothing jumps while the user types.
    final small = MediaQuery.sizeOf(context).height < _smallScreenHeight;

    // There is no AppBar here to choose the color of the status-bar icons,
    // so AnnotatedRegion does it: dark icons in light mode, and vice versa.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          // LayoutBuilder gives the free height, so that a short form is
          // centered on a tall screen and a long one simply scrolls.
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: 440,
                    minHeight: constraints.maxHeight,
                  ),
                  child: Padding(
                    padding: small
                        ? const EdgeInsets.fromLTRB(16, 4, 16, 16)
                        : const EdgeInsets.fromLTRB(20, 12, 20, 28),
                    child: Column(
                      // The buttons stay at the top, the rest is centered in
                      // what is left.
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _TopButtons(showBack: showBack),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(height: small ? 0 : 28),
                            Center(
                              child: AppLogo(
                                size: small ? smallLogoSize : logoSize,
                              ),
                            ),
                            SizedBox(height: small ? 4 : 20),
                            Semantics(
                              header: true,
                              child: Text(
                                title,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.headlineSmall,
                              ),
                            ),
                            SizedBox(height: small ? 0 : 4),
                            if (subtitle != null)
                              Text(
                                subtitle!,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            if (badge != null) Center(child: badge),
                            SizedBox(height: small ? 8 : 20),
                            if (bodyInCard)
                              _FormCard(
                                padding: small
                                    ? const EdgeInsets.fromLTRB(16, 12, 16, 16)
                                    : const EdgeInsets.all(22),
                                child: body,
                              )
                            else
                              body,
                            SizedBox(height: small ? 4 : 16),
                            ...footer,
                          ],
                        ),
                        const SizedBox.shrink(),
                      ],
                    ),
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

/// Back (not on S-0), light / dark and language.
class _TopButtons extends StatelessWidget {
  const _TopButtons({required this.showBack});

  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return IconTheme.merge(
      data: IconThemeData(color: context.appColors.primaryInk),
      child: showBack
          ? const Row(
              children: [
                RoundSurface(child: BackButton()),
                Spacer(),
                RoundSurface(child: AppearanceButton()),
                SizedBox(width: 8),
                RoundSurface(child: LanguageMenuButton()),
              ],
            )
          // Without a back button the two sit at the physical right and in
          // the same order in every language, so they do not jump to the
          // other side when the language changes.
          : const Row(
              textDirection: TextDirection.ltr,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                RoundSurface(child: AppearanceButton()),
                SizedBox(width: 8),
                RoundSurface(child: LanguageMenuButton()),
              ],
            ),
    );
  }
}

class _FormCard extends StatelessWidget {
  const _FormCard({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: colors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: colors.cardBorder),
      ),
      child: Padding(
        padding: padding,
        // Buttons in the card have the same 16 px corners as the fields.
        child: FilledButtonTheme(
          data: FilledButtonThemeData(
            style: FilledButtonTheme.of(context).style?.copyWith(
              shape: WidgetStatePropertyAll(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// The link under the card that leads to the other screen.
class AuthFooterLink extends StatelessWidget {
  const AuthFooterLink({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    style: TextButton.styleFrom(
      foregroundColor: context.appColors.primaryInk,
      textStyle: Theme.of(context).textTheme.titleMedium,
    ),
    onPressed: onPressed,
    child: Text(label, textAlign: TextAlign.center),
  );
}

/// Like `Form.validate()`, and also scrolls to a field with an error, so the
/// message under it is on the screen: the field the user is in if it is
/// wrong, or else the first wrong one.
bool validateAndShowErrors(GlobalKey<FormState> formKey) {
  final wrong = formKey.currentState!.validateGranularly();
  if (wrong.isEmpty) return true;

  final focused = primaryFocus?.context
      ?.findAncestorStateOfType<FormFieldState<String>>();
  final field = wrong.contains(focused) ? focused! : wrong.first;
  // The error text takes its place only in the next frame.
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    // Both edges: scrolls only as much as needed, up or down.
    for (final edge in [
      ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      ScrollPositionAlignmentPolicy.keepVisibleAtStart,
    ]) {
      if (!field.mounted) return;
      await Scrollable.ensureVisible(
        field.context,
        duration: const Duration(milliseconds: 200),
        alignmentPolicy: edge,
      );
    }
  });
  return false;
}
