import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Terracotta "AI" pill (auto_awesome icon + [label]). Marks values that come
/// from the AI model, so the user knows they can check and change them.
class AiBadge extends StatelessWidget {
  const AiBadge({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: ShapeDecoration(
        color: colors.aiBadge,
        shape: StadiumBorder(side: BorderSide(color: colors.amber)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, size: 17, color: colors.onAiBadge),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: colors.onAiBadge,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
