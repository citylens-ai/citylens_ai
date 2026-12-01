import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';

/// Shows "Severity N". Severity 4-5 is highlighted with the error color.
class SeverityLabel extends StatelessWidget {
  const SeverityLabel({super.key, required this.severity});

  final int severity;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isHigh = severity >= 4;

    return Text(
      AppLocalizations.of(context).severityValue(severity),
      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
        color: isHigh ? colors.error : colors.onSurfaceVariant,
        fontWeight: isHigh ? FontWeight.bold : null,
      ),
    );
  }
}
