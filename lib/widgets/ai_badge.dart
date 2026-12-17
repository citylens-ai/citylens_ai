import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Warm terracotta (#D67D53) AI pill badge ("הצעת AI" by default).
/// Marks values suggested by the AI model with >= 4.5:1 text contrast.
class AiBadge extends StatelessWidget {
  const AiBadge({super.key, this.label = 'הצעת AI'});

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: ShapeDecoration(
        color: colors.urgentBadge,
        shape: StadiumBorder(side: BorderSide(color: colors.urgentAccent)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.auto_awesome, size: 17, color: colors.onUrgentBadge),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: colors.onUrgentBadge,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
