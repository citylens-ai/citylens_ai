import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/language_menu_button.dart';
import '../appearance/appearance_button.dart';

/// The shared layout of S-1 and S-11, designed by simadokhan: a calm plain
/// background, round buttons at the top, a small logo with a title, and the
/// form in a rounded card. Colors come from the theme.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.title,
    required this.subtitle,
    required this.form,
    required this.footer,
    this.logoSize = 65,
    this.showBack = false,
  });

  final String title;
  final String subtitle;

  /// Inside the card.
  final Widget form;

  /// Under the card.
  final List<Widget> footer;
  final double logoSize;

  /// S-11 has a back button. S-1 is the first screen, so it has none.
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
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Padding(
                      padding: small
                          ? const EdgeInsets.fromLTRB(16, 4, 16, 16)
                          : const EdgeInsets.fromLTRB(20, 12, 20, 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _TopButtons(showBack: showBack),
                          SizedBox(height: small ? 0 : 28),
                          Center(child: AppLogo(size: small ? 48 : logoSize)),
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
                          Text(
                            subtitle,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          SizedBox(height: small ? 8 : 20),
                          _FormCard(
                            padding: small
                                ? const EdgeInsets.fromLTRB(16, 12, 16, 16)
                                : const EdgeInsets.all(22),
                            child: form,
                          ),
                          SizedBox(height: small ? 4 : 16),
                          ...footer,
                        ],
                      ),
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

/// Back (S-11 only), light / dark and language.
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
                _RoundSurface(child: BackButton()),
                Spacer(),
                _RoundSurface(child: AppearanceButton()),
                SizedBox(width: 8),
                _RoundSurface(child: LanguageMenuButton()),
              ],
            )
          // Without a back button the two sit at the physical right and in
          // the same order in every language, so they do not jump to the
          // other side when the language changes.
          : const Row(
              textDirection: TextDirection.ltr,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                _RoundSurface(child: AppearanceButton()),
                SizedBox(width: 8),
                _RoundSurface(child: LanguageMenuButton()),
              ],
            ),
    );
  }
}

/// The card color with a soft border, round at both ends: a circle around an
/// icon button, a pill around the language button.
class _RoundSurface extends StatelessWidget {
  const _RoundSurface({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: colors.surfaceCard,
      shape: StadiumBorder(side: BorderSide(color: colors.cardBorder)),
      clipBehavior: Clip.antiAlias,
      child: child,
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
