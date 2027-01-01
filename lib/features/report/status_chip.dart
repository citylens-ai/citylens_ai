import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../theme.dart';

/// Pill that shows an issue status: received (teal), planned (terracotta),
/// fixed (green). Soft background, strong text, colored dot and border.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.noRepair = false});

  final IssueStatus status;

  /// Closed without a repair (SF-8, FR-60): other words than "fixed".
  final bool noRepair;

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final colors = switch (status) {
      IssueStatus.received => appColors.statusReceived,
      IssueStatus.planned => appColors.statusPlanned,
      IssueStatus.fixed => appColors.statusFixed,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: ShapeDecoration(
        color: colors.background,
        shape: StadiumBorder(side: BorderSide(color: colors.accent)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 10, color: colors.accent),
          const SizedBox(width: 6),
          // Flexible: long labels wrap instead of overflowing at 130%.
          Flexible(
            child: Text(
              noRepair
                  ? AppLocalizations.of(context).statusNoRepair
                  : status.label(AppLocalizations.of(context)),
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: colors.foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
