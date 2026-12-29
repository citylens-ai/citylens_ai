import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../models/issue.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/message_card.dart';
import '../../widgets/plain_header.dart';
import '../appearance/appearance_button.dart';
import 'issue_action_sheet.dart';
import 'live_map_tab.dart';
import 'metrics_tab.dart';
import 'rounded_tabs.dart';
import 'status_tab.dart';

/// S-8: the manager's ops room ("חדר מצב", SF-6; manager home).
///
/// Listens to ALL issues once (FR-24); the three tabs work on that one list,
/// so filtering, the sections and the metrics cost no extra Firestore reads. The daily route
/// (S-2) is reached from the Drawer, task details (S-5) from an issue.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Stream<List<Issue>>? _issues;

  /// The newest list, for an open issue sheet: it lies above this screen, so
  /// a rebuild of the tabs does not reach it.
  final ValueNotifier<List<Issue>> _latest = ValueNotifier(const []);

  @override
  void dispose() {
    _latest.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Created once: a new stream on every build would restart the listener.
    if (_issues == null) {
      // SF-3: load the priority boosts in the background (FR-39, FR-40).
      AppServices.of(context).priority.ensureLoaded();
    }
    _issues ??= AppServices.of(context).issues.watchIssues().map((issues) {
      if (mounted) _latest.value = issues;
      return issues;
    });
  }

  void _openIssue(Issue issue) =>
      showIssueActionSheet(context, issue, live: _latest);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        drawer: const AppDrawer(),
        // SafeArea keeps the last issue above the phone's navigation bar.
        body: SafeArea(
          top: false, // the header already handles the status bar
          child: Column(
            children: [
              PlainHeader(
                title: l10n.dashboardTitle,
                leading: const DrawerButton(),
                actions: const [
                  AppearanceButton(),
                  LanguageMenuButton(iconOnly: true),
                ],
              ),
              RoundedTabs(
                labels: [l10n.tabLiveMap, l10n.tabStatus, l10n.tabMetrics],
              ),
              Expanded(
                child: StreamBuilder<List<Issue>>(
                  stream: _issues,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: MessageCard(
                            icon: Icons.cloud_off,
                            title: l10n.issuesLoadError,
                          ),
                        ),
                      );
                    }
                    final issues = snapshot.data;
                    if (issues == null) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    return TabBarView(
                      children: [
                        LiveMapTab(issues: issues, onIssueTap: _openIssue),
                        StatusTab(issues: issues, onIssueTap: _openIssue),
                        MetricsTab(issues: issues),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
