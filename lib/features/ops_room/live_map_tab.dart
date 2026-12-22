import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../priority/priority_breakdown.dart';
import 'issue_filter.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/issue_type_icon.dart';
import 'ops_issues_map.dart';
import '../../widgets/severity_label.dart';
import 'urgent_badge.dart';
import 'issue_action_sheet.dart';
import 'issue_filter_bar.dart';

/// The "מפה חיה" tab of the ops room (S-8, FR-24, FR-25): filter chips, the
/// map of the matching issues, and the same issues as a list (easier with
/// a screen reader or large text). Tapping an issue opens its action card.
class LiveMapTab extends StatefulWidget {
  const LiveMapTab({super.key, required this.issues});

  /// All issues from the stream (open and fixed).
  final List<Issue> issues;

  @override
  State<LiveMapTab> createState() => _LiveMapTabState();
}

class _LiveMapTabState extends State<LiveMapTab> {
  IssueFilter _filter = IssueFilter.initial;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    // Sorts again when the places or the rain forecast arrive (SF-3).
    valueListenable: AppServices.of(context).priority,
    builder: (context, boosts, _) => _buildList(context, boosts),
  );

  Widget _buildList(BuildContext context, PriorityBoosts boosts) {
    final l10n = AppLocalizations.of(context);
    final shown = _filter.apply(widget.issues, DateTime.now(), boosts: boosts);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        IssueFilterBar(
          filter: _filter,
          onChanged: (filter) => setState(() => _filter = filter),
        ),
        const SizedBox(height: 12),
        if (widget.issues.isEmpty)
          _EmptyCard(text: l10n.noIssuesYet)
        else if (shown.isEmpty)
          _EmptyCard(
            text: l10n.noMatchingIssues,
            action: OutlinedButton.icon(
              onPressed: () => setState(() => _filter = IssueFilter.initial),
              icon: const Icon(Icons.filter_alt_off),
              label: Text(l10n.clearFilter),
            ),
          )
        else ...[
          OpsIssuesMap(
            // A new key per filter: the map fits the new set of issues.
            key: ValueKey(_filter),
            issues: shown,
            onIssueTap: (issue) => showIssueActionSheet(context, issue),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.issuesShown(shown.length),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          for (final issue in shown)
            _IssueRow(
              issue: issue,
              onTap: () => showIssueActionSheet(context, issue),
            ),
        ],
      ],
    );
  }
}

class _IssueRow extends StatelessWidget {
  const _IssueRow({required this.issue, required this.onTap});

  final Issue issue;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    return Card(
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          backgroundColor: colors.severityColor(issue.severity),
          foregroundColor: colors.onSeverityColor(issue.severity),
          child: Icon(issue.type.icon),
        ),
        title: Text(issue.type.label(l10n)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SeverityLabel(severity: issue.severity),
              Text(issue.status.label(l10n)),
              if (issue.isUrgent) const UrgentBadge(),
            ],
          ),
        ),
        trailing: const Icon(Icons.chevron_right),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (action != null) ...[const SizedBox(height: 12), action!],
          ],
        ),
      ),
    );
  }
}
