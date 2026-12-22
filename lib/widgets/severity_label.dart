import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme.dart';

/// "Severity N" as a colored pill: calm teal (1) ... red (5).
class SeverityLabel extends StatelessWidget {
  const SeverityLabel({super.key, required this.severity});

  final int severity;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: ShapeDecoration(
        color: colors.severityColor(severity),
        shape: const StadiumBorder(),
      ),
      child: Text(
        AppLocalizations.of(context).severityValue(severity),
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: colors.onSeverityColor(severity),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
