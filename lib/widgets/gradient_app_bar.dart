import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// AppBar with the brand gradient, dark in both modes.
///
/// AppBarTheme can only hold a single background color, so this small
/// wrapper paints the gradient from the theme in `flexibleSpace`
/// (the area behind the AppBar content). Title, icons and text style
/// still come from AppBarTheme.
class GradientAppBar extends StatelessWidget implements PreferredSizeWidget {
  const GradientAppBar({
    super.key,
    required this.title,
    this.actions,
    this.bottom,
  });

  final Widget title;
  final List<Widget>? actions;

  /// Optional widget under the title, for example a TabBar.
  final PreferredSizeWidget? bottom;

  /// Scaffold needs to know the AppBar height before it builds it.
  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (bottom?.preferredSize.height ?? 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: title,
      actions: actions,
      bottom: bottom,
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
