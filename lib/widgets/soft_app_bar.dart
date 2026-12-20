import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'language_menu_button.dart';

/// Soft, calm header bar with optional [LanguageMenuButton], subtle 1 px bottom
/// border, and >= 48 px touch targets for all actions.
class SoftAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SoftAppBar({
    super.key,
    required this.title,
    this.leading,
    this.actions,
    this.showLanguageSwitcher = true,
    this.bottom,
  });

  final Widget title;
  final Widget? leading;
  final List<Widget>? actions;
  final bool showLanguageSwitcher;
  final PreferredSizeWidget? bottom;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AppBar(
      leading: leading,
      title: title,
      centerTitle: false,
      backgroundColor: isDark ? colors.surfaceCard : colors.canvas,
      foregroundColor: colors.primaryInk,
      iconTheme: IconThemeData(color: colors.primaryInk),
      actionsIconTheme: IconThemeData(color: colors.primaryInk),
      titleTextStyle: theme.textTheme.titleLarge?.copyWith(
        color: colors.primaryInk,
        fontWeight: FontWeight.w700,
      ),
      actions: [
        ...?actions,
        if (showLanguageSwitcher) const LanguageMenuButton(),
        const SizedBox(width: 4),
      ],
      bottom: PreferredSize(
        preferredSize: Size.fromHeight(
          1 + (bottom?.preferredSize.height ?? 0),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ?bottom,
            Divider(height: 1, thickness: 1, color: colors.cardBorder),
          ],
        ),
      ),
    );
  }
}
