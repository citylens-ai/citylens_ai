import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';

/// The terracotta "urgent" pill (FR-25), as tall as a StatusChip.
class UrgentBadge extends StatelessWidget {
  const UrgentBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.urgentBadge,
        border: Border.all(color: colors.urgentAccent),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.priority_high, size: 18, color: colors.onUrgentBadge),
          const SizedBox(width: 2),
          Flexible(
            child: Text(
              AppLocalizations.of(context).urgentBadge,
              style: TextStyle(
                color: colors.onUrgentBadge,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
