import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';

/// The severity number (1-5) in a circle of its color, for the issue cards of
/// S-8. A screen reader says "severity 4", not only "4".
class SeverityBadge extends StatelessWidget {
  const SeverityBadge({super.key, required this.severity});

  final int severity;

  static const double size = 44;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Semantics(
      label: AppLocalizations.of(context).severityValue(severity),
      excludeSemantics: true,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.severityColor(severity),
        ),
        child: Text(
          '$severity',
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: colors.onSeverityColor(severity)),
        ),
      ),
    );
  }
}
