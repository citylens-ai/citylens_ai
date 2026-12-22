import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../models/issue.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/language_menu_button.dart';
import 'live_map_tab.dart';
import 'metrics_tab.dart';

/// S-8: the manager's ops room ("חדר מצב", SF-6; manager home).
///
/// Listens to ALL issues once (FR-24); both tabs work on that one list, so
/// filtering and the metrics cost no extra Firestore reads. The daily route
/// (S-2) is reached from the Drawer, task details (S-5) from an issue.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Stream<List<Issue>>? _issues;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Created once: a new stream on every build would restart the listener.
    if (_issues == null) {
      // SF-3: load the priority boosts in the background (FR-39, FR-40).
      AppServices.of(context).priority.ensureLoaded();
    }
    _issues ??= AppServices.of(context).issues.watchIssues();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final appBarTheme = Theme.of(context).appBarTheme;
    final onBar = appBarTheme.foregroundColor ?? Colors.white;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: GradientAppBar(
          title: Text(l10n.dashboardTitle),
          actions: const [LanguageMenuButton()],
          bottom: TabBar(
            labelColor: onBar,
            unselectedLabelColor: onBar.withValues(alpha: 0.75),
            indicatorColor: onBar,
            labelStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
            unselectedLabelStyle: const TextStyle(fontSize: 16),
            tabs: [
              Tab(icon: const Icon(Icons.map_outlined), text: l10n.tabLiveMap),
              Tab(
                icon: const Icon(Icons.insights_outlined),
                text: l10n.tabMetrics,
              ),
            ],
          ),
        ),
        drawer: const AppDrawer(),
        body: StreamBuilder<List<Issue>>(
          stream: _issues,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    l10n.issuesLoadError,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyLarge,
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
                LiveMapTab(issues: issues),
                MetricsTab(issues: issues),
              ],
            );
          },
        ),
      ),
    );
  }
}
