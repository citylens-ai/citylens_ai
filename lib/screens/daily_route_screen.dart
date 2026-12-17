import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_services.dart';
import '../l10n/app_localizations.dart';
import '../logic/route_planner.dart';
import '../route/daily_route_controller.dart';
import '../routes.dart';
import '../theme.dart';
import '../widgets/app_drawer.dart';
import '../widgets/app_logo.dart';
import '../widgets/gradient_app_bar.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/map_card.dart';
import '../widgets/osm_layers.dart';
import '../widgets/priority_line.dart';
import '../widgets/route_map.dart';
import '../widgets/severity_label.dart';
import '../widgets/task_card.dart';

/// Mock preview states for S-2 (Daily Route) in the UI Sandbox.
enum DailyRoutePreviewState {
  activeRoute,
  empty,
  depotNotice,
  offlineMap,
}

/// S-2: the crew's daily route (crew home, SF-4: FR-12, FR-13). The manager
/// can open it too.
///
/// When [useMockPreview] is true (UI Sandbox), renders the redesigned car-mount
/// friendly S-2 layout using local mock stops without touching controllers.
class DailyRouteScreen extends StatefulWidget {
  const DailyRouteScreen({
    super.key,
    this.useMockPreview = false,
    this.previewState = DailyRoutePreviewState.activeRoute,
    this.currentLanguageCode,
    this.onLanguageSelected,
    this.onThemeModeToggle,
    this.onTaskTap,
  });

  final bool useMockPreview;
  final DailyRoutePreviewState previewState;
  final String? currentLanguageCode;
  final ValueChanged<String>? onLanguageSelected;
  // TODO(integration): connect theme mode toggle to persistent app settings
  final VoidCallback? onThemeModeToggle;
  // TODO(integration): connect task tap to S-5 TaskDetailsScreen
  final ValueChanged<String>? onTaskTap;

  @override
  State<DailyRouteScreen> createState() => _DailyRouteScreenState();
}

class _DailyRouteScreenState extends State<DailyRouteScreen> {
  DailyRouteController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.useMockPreview) return;
    // The services need `context`, so the controller is created here, once.
    if (_controller != null) return;
    final services = AppServices.of(context);
    _controller = DailyRouteController(
      issues: services.issues,
      location: services.location,
      priority: services.priority,
    )..start();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _openTask(RouteStop stop) => Navigator.pushNamed(
    context,
    AppRoutes.taskDetails,
    // S-5 loads the issue by its id (SF-5).
    arguments: stop.issue.id,
  );

  @override
  Widget build(BuildContext context) {
    if (widget.useMockPreview) {
      return _DailyRouteMockPreview(
        previewState: widget.previewState,
        currentLanguageCode: widget.currentLanguageCode,
        onLanguageSelected: widget.onLanguageSelected,
        onThemeModeToggle: widget.onThemeModeToggle,
        onTaskTap: widget.onTaskTap,
      );
    }
    final l10n = AppLocalizations.of(context);
    final controller = _controller!;

    return Scaffold(
      appBar: GradientAppBar(
        title: Text(l10n.dailyRouteTitle),
        actions: [
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) => IconButton(
              tooltip: l10n.refreshRoute,
              icon: const Icon(Icons.refresh),
              onPressed: controller.locating ? null : controller.refresh,
            ),
          ),
          const LanguageMenuButton(),
        ],
      ),
      drawer: const AppDrawer(),
      // SafeArea keeps the last task above the phone's navigation bar.
      body: SafeArea(
        top: false, // the AppBar already handles the status bar
        child: ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            final plan = controller.plan;
            if (plan == null) {
              return controller.loadFailed
                  ? _Message(text: l10n.issuesLoadError, icon: Icons.cloud_off)
                  : const Center(child: CircularProgressIndicator());
            }
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (controller.loadFailed)
                  _Notice(text: l10n.issuesLoadError, icon: Icons.cloud_off),
                if (plan.start.fromDepot)
                  _Notice(
                    text: l10n.routeFromDepot,
                    icon: Icons.warehouse_outlined,
                  ),
                if (plan.stops.isEmpty)
                  _Message(text: l10n.noOpenTasks, icon: Icons.task_alt)
                else ...[
                  RouteMap(plan: plan, onStopTap: _openTask),
                  const SizedBox(height: 12),
                  _SummaryCard(plan: plan),
                  const SizedBox(height: 4),
                  for (final stop in plan.stops)
                    TaskCard(
                      key: ValueKey(stop.issue.id),
                      number: stop.number,
                      issue: stop.issue,
                      priority: controller.priorityOf(stop.issue),
                      onTap: () => _openTask(stop),
                    ),
                ],
              ],
            );
          },
        ),
      ),
      // Sprint 2: the "Start drive" button (l10n.startDrive) goes here, when
      // drive mode (S-3) works on real data. See route_access.dart.
    );
  }
}

/// "6 tasks · 2.4 km · 1:35 hours" (FR-12).
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.plan});

  final RoutePlan plan;

  /// Minutes as h:mm, like the wireframes.
  static String _duration(int minutes) =>
      '${minutes ~/ 60}:${(minutes % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final appColors = context.appColors;

    return Card(
      color: appColors.tealTint,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary,
          foregroundColor: theme.colorScheme.onPrimary,
          child: const Icon(Icons.route),
        ),
        title: Text(
          l10n.routeTotals(
            plan.stops.length,
            plan.totalKm.toStringAsFixed(1),
            _duration(plan.totalMinutes),
          ),
          style: theme.textTheme.titleMedium?.copyWith(
            color: appColors.onTealTint,
          ),
        ),
      ),
    );
  }
}

/// A one-line notice above the route (start from the depot, stale data).
class _Notice extends StatelessWidget {
  const _Notice({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
          ],
        ),
      ),
    );
  }
}

/// A centred message: no open tasks, or the issues did not load.
class _Message extends StatelessWidget {
  const _Message({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 56, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(
            text,
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}


@immutable
class _MockRouteStop {
  const _MockRouteStop({
    required this.id,
    required this.number,
    required this.point,
    required this.icon,
    required this.title,
    required this.severity,
    required this.placeAndReporters,
    required this.score,
    required this.priorityBreakdown,
    this.isUrgent = false,
  });

  final String id;
  final int number;
  final LatLng point;
  final IconData icon;
  final String title;
  final int severity;
  final String placeAndReporters;
  final int score;
  final String priorityBreakdown;
  final bool isUrgent;
}

/// Redesigned S-2 (Daily Route) car-mount friendly presentation widget driven
/// by local mock data.
class _DailyRouteMockPreview extends StatefulWidget {
  const _DailyRouteMockPreview({
    required this.previewState,
    this.currentLanguageCode,
    this.onLanguageSelected,
    this.onThemeModeToggle,
    this.onTaskTap,
  });

  final DailyRoutePreviewState previewState;
  final String? currentLanguageCode;
  final ValueChanged<String>? onLanguageSelected;
  final VoidCallback? onThemeModeToggle;
  final ValueChanged<String>? onTaskTap;

  @override
  State<_DailyRouteMockPreview> createState() => _DailyRouteMockPreviewState();
}

class _DailyRouteMockPreviewState extends State<_DailyRouteMockPreview> {
  bool _mapOffline = false;
  int _tileErrors = 0;
  final Map<String, GlobalKey> _cardKeys = {};
  String? _highlightedStopId;
  Timer? _highlightTimer;

  @override
  void dispose() {
    _highlightTimer?.cancel();
    super.dispose();
  }

  void _onMapStopTap(String stopId) {
    _highlightTimer?.cancel();
    setState(() => _highlightedStopId = stopId);
    _highlightTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _highlightedStopId = null);
    });
    final targetContext = _cardKeys[stopId]?.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        alignment: 0.2,
      );
    }
  }

  @override
  void didUpdateWidget(covariant _DailyRouteMockPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.previewState != oldWidget.previewState) {
      _mapOffline = widget.previewState == DailyRoutePreviewState.offlineMap;
      _tileErrors = 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _DailyRouteCopy.forLanguage(lang);
    final isEmpty = widget.previewState == DailyRoutePreviewState.empty;
    final showDepotNotice =
        widget.previewState == DailyRoutePreviewState.depotNotice;
    final showOfflineMap =
        _mapOffline || widget.previewState == DailyRoutePreviewState.offlineMap;

    // TODO(integration): replace mock route data with DailyRouteController / crew schedule service
    final stops = isEmpty ? const <_MockRouteStop>[] : copy.mockStops;

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Row
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Row(
                    children: [
                      const AppLogo(size: 32),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          copy.screenTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: colors.primaryInk,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        height: 42,
                        decoration: ShapeDecoration(
                          color: colors.surfaceCard,
                          shape: StadiumBorder(
                            side: BorderSide(color: colors.cardBorder),
                          ),
                        ),
                        child: LanguageMenuButton(
                          currentCode: widget.currentLanguageCode,
                          onLanguageSelected: widget.onLanguageSelected,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _S2CircleButton(
                        icon: isDark
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                        tooltip: isDark ? 'Light Mode' : 'Dark Mode',
                        onPressed: widget.onThemeModeToggle,
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: isEmpty
                      ? _S2EmptyState(
                          message: copy.emptyMessage,
                          refreshLabel: copy.refreshRoute,
                          onRefresh: () {
                            // TODO(integration): connect to DailyRouteController.refresh
                          },
                        )
                      : ListView(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                          children: [
                            // Large 24 px Rounded Map (~58% viewport height) with numbered pins & route line
                            MapCard(
                              height: (MediaQuery.sizeOf(context).height * 0.58)
                                  .clamp(320.0, 520.0),
                              borderRadius: 24,
                              isOffline: showOfflineMap,
                              offlineMessage: copy.offlineMapMessage,
                              retryLabel: copy.retry,
                              onRetry: () => setState(() {
                                _mapOffline = false;
                                _tileErrors = 0;
                              }),
                              child: FlutterMap(
                                options: const MapOptions(
                                  initialCenter: LatLng(32.8195, 35.1746),
                                  initialZoom: 15.2,
                                ),
                                children: [
                                  osmTileLayer(
                                    errorTileCallback:
                                        (tile, error, stackTrace) {
                                          _tileErrors++;
                                          if (_tileErrors >= 4 &&
                                              mounted &&
                                              !_mapOffline) {
                                            setState(() => _mapOffline = true);
                                          }
                                        },
                                  ),
                                  PolylineLayer(
                                    polylines: [
                                      Polyline(
                                        points: [
                                          for (final s in stops) s.point,
                                        ],
                                        strokeWidth: 4.5,
                                        strokeCap: StrokeCap.round,
                                        strokeJoin: StrokeJoin.round,
                                        // Fixed Deep Forest-Slate over OSM tiles in both Light & Dark Mode.
                                        color: const Color(0xFF133533),
                                      ),
                                    ],
                                  ),
                                  MarkerLayer(
                                    markers: [
                                      for (final s in stops)
                                        Marker(
                                          point: s.point,
                                          width: 48,
                                          height: 48,
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: () => _onMapStopTap(s.id),
                                            child: Center(
                                              child: Container(
                                                width: 34,
                                                height: 34,
                                                decoration: BoxDecoration(
                                                  color: colors.severityColor(
                                                    s.severity,
                                                  ),
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: colors.canvas,
                                                    width: 2,
                                                  ),
                                                ),
                                                alignment: Alignment.center,
                                                child: Text(
                                                  '${s.number}',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.bold,
                                                    color: colors.onSeverityColor(
                                                      s.severity,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            if (showDepotNotice) ...[
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.calmTint,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: colors.calmAccent),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.info_outline_rounded,
                                      size: 20,
                                      color: colors.onCalmTint,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        copy.depotStartNotice,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: colors.onCalmTint,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],

                            // High-contrast Summary Card (Car-mount friendly)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surfaceCard,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: colors.cardBorder),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: colors.calmTint,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.route_rounded,
                                      size: 22,
                                      color: colors.onCalmTint,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      copy.routeSummary,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: colors.primaryInk,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Numbered Task Cards
                            for (final stop in stops) ...[
                              _MockTaskCard(
                                key: _cardKeys.putIfAbsent(
                                  stop.id,
                                  GlobalKey.new,
                                ),
                                stop: stop,
                                isHighlighted: _highlightedStopId == stop.id,
                                onTap: () => widget.onTaskTap?.call(stop.id),
                              ),
                              const SizedBox(height: 12),
                            ],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MockTaskCard extends StatelessWidget {
  const _MockTaskCard({
    super.key,
    required this.stop,
    required this.onTap,
    this.isHighlighted = false,
  });

  final _MockRouteStop stop;
  final VoidCallback onTap;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final badgeBg = colors.severityColor(stop.severity);
    final badgeFg = colors.onSeverityColor(stop.severity);
    final cardBg = isHighlighted
        ? (stop.isUrgent ? colors.urgentBadge : colors.calmTint)
        : colors.surfaceCard;
    final borderColor = isHighlighted
        ? (stop.isUrgent ? colors.urgentAccent : colors.calmAccent)
        : (stop.isUrgent ? colors.urgentAccent : colors.cardBorder);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: borderColor,
          width: (isHighlighted || stop.isUrgent) ? 2 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 72),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: colors.cardBorder,
                      width: 1,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '${stop.number}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: badgeFg,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Icon(
                            stop.icon,
                            size: 20,
                            color: colors.primaryInk,
                          ),
                          Text(
                            stop.title,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: colors.primaryInk,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 2,
                            ),
                            decoration: ShapeDecoration(
                              color: stop.isUrgent
                                  ? colors.urgentBadge
                                  : colors.calmTint,
                              shape: StadiumBorder(
                                side: BorderSide(
                                  color: stop.isUrgent
                                      ? colors.urgentAccent
                                      : colors.calmAccent,
                                ),
                              ),
                            ),
                            child: Text(
                              '${stop.score}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: stop.isUrgent
                                    ? colors.onUrgentBadge
                                    : colors.onCalmTint,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          SeverityLabel(severity: stop.severity),
                          Text(
                            stop.placeAndReporters,
                            style: TextStyle(
                              fontSize: 13,
                              color: colors.mutedText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      PriorityBreakdownText(
                        text: stop.priorityBreakdown,
                        isUrgent: stop.isUrgent,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    color: colors.mutedText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      ),
    );
  }
}

class _S2EmptyState extends StatelessWidget {
  const _S2EmptyState({
    required this.message,
    required this.refreshLabel,
    required this.onRefresh,
  });

  final String message;
  final String refreshLabel;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: colors.surfaceCard,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: colors.calmTint,
                  shape: BoxShape.circle,
                  border: Border.all(color: colors.calmAccent),
                ),
                child: Icon(
                  Icons.task_alt_rounded,
                  size: 32,
                  color: colors.onCalmTint,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryInk,
                ),
              ),
              const SizedBox(height: 18),
              SizedBox(
                height: 48,
                child: OutlinedButton.icon(
                  onPressed: onRefresh,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(refreshLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _S2CircleButton extends StatelessWidget {
  const _S2CircleButton({
    required this.icon,
    required this.tooltip,
    this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: colors.surfaceCard,
        shape: CircleBorder(side: BorderSide(color: colors.cardBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, size: 20, color: colors.primaryInk),
          ),
        ),
      ),
    );
  }
}

class _DailyRouteCopy {
  const _DailyRouteCopy({
    required this.screenTitle,
    required this.routeSummary,
    required this.depotStartNotice,
    required this.offlineMapMessage,
    required this.retry,
    required this.emptyMessage,
    required this.refreshRoute,
    required this.mockStops,
  });

  final String screenTitle;
  final String routeSummary;
  final String depotStartNotice;
  final String offlineMapMessage;
  final String retry;
  final String emptyMessage;
  final String refreshRoute;
  final List<_MockRouteStop> mockStops;

  static _DailyRouteCopy forLanguage(String code) => switch (code) {
    'ar' => const _DailyRouteCopy(
      screenTitle: 'المسار اليومي',
      routeSummary: '9 مهام · 10.1 كم · 2:39 ساعات',
      depotStartNotice: 'يبدأ المسار من مركز البلدة (لا توجد إشارة GPS أو المسافة > 20 كم)',
      offlineMapMessage: 'الخريطة غير متاحة دون اتصال — القائمة لا تزال قابلة للاستخدام',
      retry: 'إعادة المحاولة',
      emptyMessage: 'لا توجد مهام مفتوحة',
      refreshRoute: 'تحديث المسار',
      mockStops: [
        _MockRouteStop(
          id: 'task-1',
          number: 1,
          point: LatLng(32.8191, 35.1744),
          icon: Icons.add_road_rounded,
          title: 'حفرة / طريق',
          severity: 5,
          placeAndReporters: 'قرب المدرسة · 14 مُبلّغاً',
          score: 94,
          priorityBreakdown: 'عاجل · أولوية 94: خطورة 5 (50) · 14 مُبلّغاً (20) · قرب مدرسة (12) · مطر متوقع (12)',
          isUrgent: true,
        ),
        _MockRouteStop(
          id: 'task-2',
          number: 2,
          point: LatLng(32.8202, 35.1758),
          icon: Icons.lightbulb_outline_rounded,
          title: 'إنارة الشارع',
          severity: 4,
          placeAndReporters: 'التقاطع الرئيسي · 6 مُبلّغين',
          score: 78,
          priorityBreakdown: 'أولوية 78: خطورة 4 (40) · 6 مُبلّغين (18) · انتظار يومين (20)',
        ),
        _MockRouteStop(
          id: 'task-3',
          number: 3,
          point: LatLng(32.8184, 35.1765),
          icon: Icons.alt_route_rounded,
          title: 'رصيف مكسور',
          severity: 3,
          placeAndReporters: 'قرب العيادة · 3 مُبلّغين',
          score: 64,
          priorityBreakdown: 'أولوية 64: خطورة 3 (30) · قرب عيادة (18) · انتظار يوم (16)',
        ),
      ],
    ),
    'en' => const _DailyRouteCopy(
      screenTitle: 'Daily Route',
      routeSummary: '9 tasks · 10.1 km · 2:39 hrs',
      depotStartNotice: 'Starting from village depot (no GPS fix or > 20 km away)',
      offlineMapMessage: 'Map unavailable offline — task list remains usable',
      retry: 'Retry',
      emptyMessage: 'No open tasks',
      refreshRoute: 'Refresh route',
      mockStops: [
        _MockRouteStop(
          id: 'task-1',
          number: 1,
          point: LatLng(32.8191, 35.1744),
          icon: Icons.add_road_rounded,
          title: 'Pothole / Road',
          severity: 5,
          placeAndReporters: 'Near School · 14 reporters',
          score: 94,
          priorityBreakdown: 'Urgent · Priority 94: Severity 5 (50) · 14 reporters (20) · Near school (12) · Rain tomorrow (12)',
          isUrgent: true,
        ),
        _MockRouteStop(
          id: 'task-2',
          number: 2,
          point: LatLng(32.8202, 35.1758),
          icon: Icons.lightbulb_outline_rounded,
          title: 'Street light',
          severity: 4,
          placeAndReporters: 'Main Junction · 6 reporters',
          score: 78,
          priorityBreakdown: 'Priority 78: Severity 4 (40) · 6 reporters (18) · Waiting 2 days (20)',
        ),
        _MockRouteStop(
          id: 'task-3',
          number: 3,
          point: LatLng(32.8184, 35.1765),
          icon: Icons.alt_route_rounded,
          title: 'Broken sidewalk',
          severity: 3,
          placeAndReporters: 'Near Clinic · 3 reporters',
          score: 64,
          priorityBreakdown: 'Priority 64: Severity 3 (30) · Near clinic (18) · Waiting 1 day (16)',
        ),
      ],
    ),
    _ => const _DailyRouteCopy(
      screenTitle: 'מסלול יומי',
      routeSummary: '9 משימות · 10.1 ק"מ · 2:39 שעות',
      depotStartNotice: 'המסלול מחושב ממרכז היישוב (אין קליטת GPS או מרחק מעל 20 ק"מ)',
      offlineMapMessage: 'המפה אינה זמינה במצב לא מקוון — הרשימה זמינה כרגיל',
      retry: 'נסה שוב',
      emptyMessage: 'אין משימות פתוחות',
      refreshRoute: 'רענן מסלול',
      mockStops: [
        _MockRouteStop(
          id: 'task-1',
          number: 1,
          point: LatLng(32.8191, 35.1744),
          icon: Icons.add_road_rounded,
          title: 'כביש / בור',
          severity: 5,
          placeAndReporters: 'ליד בית הספר · 14 מדווחים',
          score: 94,
          priorityBreakdown: 'דחופה · עדיפות 94: חומרה 5 (50) · 14 מדווחים (20) · ליד בית ספר (12) · גשם מחר (12)',
          isUrgent: true,
        ),
        _MockRouteStop(
          id: 'task-2',
          number: 2,
          point: LatLng(32.8202, 35.1758),
          icon: Icons.lightbulb_outline_rounded,
          title: 'תאורת רחוב',
          severity: 4,
          placeAndReporters: 'הצומת המרכזי · 6 מדווחים',
          score: 78,
          priorityBreakdown: 'עדיפות 78: חומרה 4 (40) · 6 מדווחים (18) · ממתינה יומיים (20)',
        ),
        _MockRouteStop(
          id: 'task-3',
          number: 3,
          point: LatLng(32.8184, 35.1765),
          icon: Icons.alt_route_rounded,
          title: 'מדרכה שבורה',
          severity: 3,
          placeAndReporters: 'ליד המרפאה · 3 מדווחים',
          score: 64,
          priorityBreakdown: 'עדיפות 64: חומרה 3 (30) · ליד מרפאה (18) · ממתינה יום (16)',
        ),
      ],
    ),
  };
}
