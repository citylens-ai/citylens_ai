import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../task_problems/needs_decision_section.dart';
import 'issue_card.dart';
import 'status_section_header.dart';
import 'status_sections.dart';

/// The tab "Status and tasks" of the ops room (S-8, SF-17, FR-67), in
/// the order of the work: received but not planned yet, planned, and fixed in
/// the last 7 days. Always over all issues, not the map filter. Tapping an issue opens its action sheet.
class StatusTab extends StatelessWidget {
  const StatusTab({super.key, required this.issues, required this.onIssueTap});

  /// All issues from the stream (open and fixed).
  final List<Issue> issues;
  final ValueChanged<Issue> onIssueTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    return ValueListenableBuilder(
      // Sorts again when the places or the rain forecast arrive (SF-3).
      valueListenable: AppServices.of(context).priority,
      builder: (context, boosts, _) {
        final sections = StatusSections.of(
          issues,
          DateTime.now(),
          boosts: boosts,
        );
        return CustomScrollView(
          slivers: [
            // SF-8 (FR-47): first what waits for the manager.
            SliverToBoxAdapter(child: NeedsDecisionSection(issues: issues)),
            // In the order of the work: decide, do, done.
            ..._section(
              title: l10n.sectionReceived,
              hint: l10n.sectionReceivedHint,
              empty: l10n.noReceived,
              colors: colors.statusReceived,
              issues: sections.received,
            ),
            ..._section(
              title: l10n.sectionPlanned,
              hint: l10n.sectionPlannedHint,
              empty: l10n.noPlanned,
              colors: colors.statusPlanned,
              issues: sections.planned,
            ),
            ..._section(
              title: l10n.metricFixed7Days,
              empty: l10n.noRecentlyFixed,
              colors: colors.statusFixed,
              issues: sections.recentlyFixed,
            ),
          ],
        );
      },
    );
  }

  List<Widget> _section({
    required String title,
    String? hint,
    required String empty,
    required StatusColors colors,
    required List<Issue> issues,
  }) => [
    SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverToBoxAdapter(
        child: StatusSectionHeader(
          title: title,
          count: issues.length,
          colors: colors,
          hint: hint,
        ),
      ),
    ),
    SliverPadding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      sliver: issues.isEmpty
          ? SliverToBoxAdapter(child: _EmptySection(text: empty))
          // Builds only the cards near the screen: a village can have
          // hundreds of open issues.
          : SliverList.builder(
              itemCount: issues.length,
              itemBuilder: (context, i) => IssueCard(
                key: ValueKey(issues[i].id),
                issue: issues[i],
                onTap: () => onIssueTap(issues[i]),
              ),
            ),
    ),
  ];
}

class _EmptySection extends StatelessWidget {
  const _EmptySection({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.inbox_outlined, color: colors.mutedText),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text, style: Theme.of(context).textTheme.bodyLarge),
            ),
          ],
        ),
      ),
    );
  }
}
