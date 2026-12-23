import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// The card color with a soft border, round at both ends: a circle around an
/// icon button, a pill around the language button. Designed by simadokhan.
class RoundSurface extends StatelessWidget {
  const RoundSurface({super.key, required this.child});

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
