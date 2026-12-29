import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// The tabs of the ops room (S-8): a rounded box, with the chosen tab in the
/// calm color. A real [TabBar], so swiping between the tabs and "tab 1 of 3"
/// in a screen reader keep working. Needs a [DefaultTabController] above it.
class RoundedTabs extends StatelessWidget {
  const RoundedTabs({super.key, required this.labels});

  final List<String> labels;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final style = Theme.of(context).textTheme.titleSmall;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: colors.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.cardBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: TabBar(
            dividerColor: Colors.transparent,
            indicatorSize: TabBarIndicatorSize.tab,
            indicator: BoxDecoration(
              color: colors.calmTint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.calmAccent),
            ),
            splashBorderRadius: BorderRadius.circular(12),
            labelPadding: const EdgeInsets.symmetric(horizontal: 1),
            labelStyle: style,
            unselectedLabelStyle: style?.copyWith(fontWeight: FontWeight.w600),
            labelColor: colors.onCalmTint,
            unselectedLabelColor: colors.mutedText,
            tabs: [
              // Not Tab(text: ...): that is always one line, and three tabs
              // need two on a small phone or with large text.
              for (final label in labels)
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Center(
                    heightFactor: 1,
                    child: Text(label, textAlign: TextAlign.center),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
