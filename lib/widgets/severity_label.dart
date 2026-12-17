import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../theme.dart';

/// "Severity N" (1–5) as a soft rounded pill with >= 4.5:1 contrast.
class SeverityLabel extends StatelessWidget {
  const SeverityLabel({super.key, required this.severity, this.labelOverride});

  final int severity;
  final String? labelOverride;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final label =
        labelOverride ?? l10n?.severityValue(severity) ?? 'חומרה $severity';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: ShapeDecoration(
        color: colors.severityColor(severity),
        shape: const StadiumBorder(),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          color: colors.onSeverityColor(severity),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
