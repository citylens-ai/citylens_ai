import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// AppBar with the brand gradient (teal -> navy).
///
/// AppBarTheme can only hold a single background color, so this small
/// wrapper paints the gradient from the theme in `flexibleSpace`
/// (the area behind the AppBar content). Title, icons and text style
/// still come from AppBarTheme.
class GradientAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GradientAppBar({super.key, required this.title, this.actions});

  final Widget title;
  final List<Widget>? actions;

  /// Scaffold needs to know the AppBar height before it builds it.
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: title,
      actions: actions,
      backgroundColor: Colors.transparent,
      // A Container without a child expands to fill the AppBar
      // (a bare DecoratedBox would shrink to zero size and paint nothing).
      flexibleSpace: Container(
        // New key when RTL/LTR changes: forces a fresh paint, so the
        // gradient flips at once after a live language switch.
        key: ValueKey(Directionality.of(context)),
        decoration: BoxDecoration(gradient: context.appColors.brandGradient),
      ),
    );
  }
}
