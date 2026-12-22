import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';

/// The amber "urgent" pill (FR-25), in the app's attention color.
class UrgentBadge extends StatelessWidget {
  const UrgentBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      decoration: BoxDecoration(
        color: colors.aiBadge,
        border: Border.all(color: colors.amber, width: 1.5),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.priority_high, size: 18, color: colors.onAiBadge),
          const SizedBox(width: 2),
          Flexible(
            child: Text(
              AppLocalizations.of(context).urgentBadge,
              style: TextStyle(
                color: colors.onAiBadge,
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
