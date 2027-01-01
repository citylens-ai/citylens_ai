import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../models/issue.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/message_card.dart';
import '../coverage/coverage_layer.dart';
import '../coverage/coverage_panel.dart';
import '../coverage/coverage_repository.dart';
import '../priority/priority_breakdown.dart';
import 'issue_card.dart';
import 'issue_filter.dart';
import 'issue_filter_bar.dart';
import 'ops_issues_map.dart';

/// The "מפה חיה" tab of the ops room (S-8, FR-24, FR-25): filter chips, the
/// map of the matching issues, and the same issues as a list (easier with
/// a screen reader or large text). Tapping an issue opens its action card.
class LiveMapTab extends StatefulWidget {
  const LiveMapTab({super.key, required this.issues, required this.onIssueTap});

  /// All issues from the stream (open and fixed).
  final List<Issue> issues;

  /// Opens the action sheet of an issue.
  final ValueChanged<Issue> onIssueTap;

  @override
  State<LiveMapTab> createState() => _LiveMapTabState();
}

class _LiveMapTabState extends State<LiveMapTab> {
  IssueFilter _filter = IssueFilter.initial;

  /// The coverage map (SF-15): off until the manager asks for it, and only
  /// then it is read. Null: off.
  Stream<List<CoverageCell>>? _cells;

  void _showCoverage(bool on) => setState(
    () => _cells = on ? AppServices.of(context).coverage!.watchCells() : null,
  );

  void _setFilter(IssueFilter filter) => setState(() => _filter = filter);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    // Sorts again when the places or the rain forecast arrive (SF-3).
    valueListenable: AppServices.of(context).priority,
    builder: (context, boosts, _) => StreamBuilder(
      stream: _cells,
      builder: (context, cells) => _buildList(context, boosts, cells),
    ),
  );

  Widget _buildList(
    BuildContext context,
    PriorityBoosts boosts,
    AsyncSnapshot<List<CoverageCell>> snapshot,
  ) {
    final l10n = AppLocalizations.of(context);
    final shown = _filter.apply(widget.issues, DateTime.now(), boosts: boosts);

    final isOn = _cells != null;
    final areas = groupByAge(
      // The snapshot keeps the last cells after the layer was switched off.
      isOn && !snapshot.hasError ? snapshot.data ?? const [] : const [],
      DateTime.now(),
    );
    final hasMap = shown.isNotEmpty || areas.isNotEmpty;

    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          IssueFilterBar(
            filter: _filter,
            onChanged: _setFilter,
            // With no results the card below has the same button.
            showClear: shown.isNotEmpty,
          ),
          const SizedBox(height: 8),
          if (widget.issues.isEmpty)
            MessageCard(icon: Icons.task_alt, title: l10n.noIssuesYet)
          else if (shown.isEmpty)
            MessageCard(
              icon: Icons.filter_alt_off,
              title: l10n.noMatchingIssues,
              action: SecondaryButton(
                label: l10n.clearFilter,
                icon: Icons.filter_alt_off,
                onPressed: () => _setFilter(IssueFilter.initial),
              ),
            ),
          if (hasMap)
            OpsIssuesMap(
              // A new key per filter: the map fits the new set of issues.
              key: ValueKey(_filter),
              issues: shown,
              // A finger on the map moves the map, so on a small phone it
              // leaves enough of the list to scroll with.
              height: (constraints.maxHeight * 0.5).clamp(180, 280),
              onIssueTap: widget.onIssueTap,
              areas: [if (areas.isNotEmpty) CoverageLayer(areas: areas)],
              areaPoints: [for (final area in areas) ...area.corners],
            ),
          if (AppServices.of(context).coverage != null) ...[
            const SizedBox(height: 12),
            CoveragePanel(
              isOn: isOn,
              isLoading:
                  snapshot.connectionState == ConnectionState.waiting &&
                  !snapshot.hasError,
              hasError: snapshot.hasError,
              areas: areas,
              onChanged: _showCoverage,
            ),
          ],
          if (shown.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              l10n.issuesShown(shown.length),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            for (final issue in shown)
              IssueCard(
                key: ValueKey(issue.id),
                issue: issue,
                onTap: () => widget.onIssueTap(issue),
              ),
          ],
        ],
      ),
    );
  }
}
