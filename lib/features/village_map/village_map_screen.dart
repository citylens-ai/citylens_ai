import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../models/issue.dart';
import '../../theme.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/message_card.dart';
import '../../widgets/plain_header.dart';
import '../appearance/appearance_button.dart';
import '../ops_room/issue_card.dart';
import '../ops_room/ops_issues_map.dart';
import 'village_issue_sheet.dart';
import 'village_map_data.dart';

/// S-9: the village map for residents (SF-22, FR-33, FR-34, FR-48).
///
/// The same issues are on the map and in the list below it: the list is for
/// screen readers, for large text, and for when the map does not load.
class VillageMapScreen extends StatefulWidget {
  const VillageMapScreen({super.key});

  @override
  State<VillageMapScreen> createState() => _VillageMapScreenState();
}

class _VillageMapScreenState extends State<VillageMapScreen> {
  VillageMapData? _data;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_data != null) return;
    final services = AppServices.of(context);
    _data = VillageMapData(
      issues: services.issues,
      reports: services.reports,
      seen: services.seen,
      userId: AuthScope.read(context).user!.uid,
    );
  }

  @override
  void dispose() {
    _data?.dispose();
    super.dispose();
  }

  void _openIssue(Issue issue) =>
      showVillageIssueSheet(context, issue, data: _data!);

  /// S-6 is the home screen of a resident, and always below this one.
  void _openNewReport() =>
      Navigator.of(context).popUntil((route) => route.isFirst);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      drawer: const AppDrawer(),
      // SafeArea keeps the last issue above the phone's navigation bar.
      body: SafeArea(
        top: false, // the header already handles the status bar
        child: Column(
          children: [
            PlainHeader(
              title: l10n.villageMapTitle,
              leading: const DrawerButton(),
              actions: const [
                AppearanceButton(),
                LanguageMenuButton(iconOnly: true),
              ],
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: _data!,
                builder: (context, _) => _content(l10n, _data!),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(AppLocalizations l10n, VillageMapData data) {
    if (data.hasError) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: MessageCard(
            icon: Icons.cloud_off_outlined,
            title: l10n.issuesLoadError,
          ),
        ),
      );
    }
    if (data.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    final open = data.open, fixed = data.fixed;
    final titleStyle = Theme.of(context).textTheme.titleMedium;
    Widget card(Issue issue) => IssueCard(
      key: ValueKey(issue.id),
      issue: issue,
      showUrgent: false,
      onTap: () => _openIssue(issue),
    );

    return LayoutBuilder(
      builder: (context, constraints) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          if (open.isEmpty) ...[
            MessageCard(
              icon: Icons.task_alt,
              title: l10n.noOpenIssues,
              action: PrimaryButton(
                label: l10n.newReportTitle,
                icon: Icons.add_a_photo_outlined,
                onPressed: _openNewReport,
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (open.isNotEmpty || fixed.isNotEmpty) ...[
            OpsIssuesMap(
              issues: [...fixed, ...open],
              forResidents: true,
              // A finger on the map moves the map, so on a small phone it
              // leaves enough of the list to scroll with.
              height: (constraints.maxHeight * 0.5).clamp(180, 320),
              onIssueTap: _openIssue,
            ),
            const SizedBox(height: 12),
            const _Legend(),
            const SizedBox(height: 12),
          ],
          if (open.isNotEmpty) ...[
            Text(l10n.openIssuesShown(open.length), style: titleStyle),
            const SizedBox(height: 4),
            ...open.map(card),
            const SizedBox(height: 12),
          ],
          if (fixed.isNotEmpty) ...[
            Text(l10n.metricFixed7Days, style: titleStyle),
            const SizedBox(height: 4),
            ...fixed.map(card),
          ],
        ],
      ),
    );
  }
}

/// What the colors and the signs on the map mean.
class _Legend extends StatelessWidget {
  const _Legend();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final style = Theme.of(context).textTheme.bodyMedium;
    Widget sign(IconData icon, StatusColors status, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: status.background,
            border: Border.all(color: status.accent, width: 2),
          ),
          child: Icon(icon, size: 14, color: status.foreground),
        ),
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: style)),
      ],
    );

    return Wrap(
      spacing: 16,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.severityLabel, style: style),
            const SizedBox(width: 8),
            for (var severity = 1; severity <= 5; severity++)
              Container(
                width: 26,
                height: 26,
                margin: const EdgeInsetsDirectional.only(end: 4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: colors.severityColor(severity),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$severity',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: colors.onSeverityColor(severity),
                    ),
                  ),
                ),
              ),
          ],
        ),
        sign(
          Icons.build,
          colors.statusPlanned,
          IssueStatus.planned.label(l10n),
        ),
        sign(Icons.check, colors.statusFixed, IssueStatus.fixed.label(l10n)),
      ],
    );
  }
}
