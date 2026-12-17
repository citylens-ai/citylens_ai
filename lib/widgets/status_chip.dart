import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/issue.dart';
import '../theme.dart';

/// Soft rounded pill that shows an issue status: Received, Planned, or Fixed,
/// with >= 4.5:1 text contrast and 1 px accent border.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.labelOverride});

  final IssueStatus status;
  final String? labelOverride;

  static String _fallbackLabel(IssueStatus status) => switch (status) {
    IssueStatus.received => 'התקבל',
    IssueStatus.planned => 'בתכנון',
    IssueStatus.fixed => 'טופל',
  };

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final colors = switch (status) {
      IssueStatus.received => appColors.statusReceived,
      IssueStatus.planned => appColors.statusPlanned,
      IssueStatus.fixed => appColors.statusFixed,
    };
    final text =
        labelOverride ??
        (l10n != null ? status.label(l10n) : _fallbackLabel(status));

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
              text,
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
