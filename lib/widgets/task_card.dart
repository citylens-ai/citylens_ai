import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/issue.dart';
import 'severity_label.dart';

/// One numbered stop in the daily route list (S-2).
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.number,
    required this.issue,
    required this.onTap,
  });

  final int number;
  final Issue issue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(child: Text('$number')),
        // Wrap (not Row) so long text moves to the next line at 130% scale.
        title: Wrap(
          spacing: 8,
          children: [
            Text(
              issue.type.label(l10n),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            SeverityLabel(severity: issue.severity),
          ],
        ),
        subtitle: Text(
          '${issue.place} · ${l10n.reportersCount(issue.reportersCount)}',
        ),
      ),
    );
  }
}
