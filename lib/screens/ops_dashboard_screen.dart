import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../models/issue.dart';
import '../theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_logo.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/map_card.dart';
import '../widgets/osm_layers.dart';
import '../widgets/severity_label.dart';
import '../widgets/status_chip.dart';

/// Mock preview states for S-8 (Ops Room / Manager Dashboard) in the UI Sandbox.
enum OpsDashboardPreviewState {
  liveMapAndList,
  emptyFilterMatch,
  urgentToggleActive,
  offlineMapNotice,
  statusQueueTab,
  metricsTab,
}

/// Page 8 (S-8) — Ops Room / Manager Dashboard (`/dashboard` — Manager Home).
///
/// 3-tab mobile-first Ops Room with local mock data:
/// - Tab 1 ("מפה חיה"): active open items only (`received` + `planned`),
///   S-6-synced type chips + `4+`, 24 px OSM map with terracotta urgent rings,
///   urgent-first synchronized list, and 24 px issue bottom sheet.
/// - Tab 2 ("סטטוס ומשימות"): no-map status queue grouped into Planned, Done This
///   Week, and Received & Unworked.
/// - Tab 3 ("מדדים וגרפים"): 2-column MetricCard grid + Open Issues by Type bar
///   breakdown + 7-day Incoming vs. Completed trend chart.
class OpsDashboardScreen extends StatefulWidget {
  const OpsDashboardScreen({
    super.key,
    this.previewState = OpsDashboardPreviewState.liveMapAndList,
    this.currentLanguageCode,
    this.onLanguageSelected,
    this.onThemeModeToggle,
    this.onOpenTaskDetails,
  });

  final OpsDashboardPreviewState previewState;
  final String? currentLanguageCode;
  final ValueChanged<String>? onLanguageSelected;
  // TODO(integration): connect theme mode toggle to persistent app settings
  final VoidCallback? onThemeModeToggle;
  // TODO(integration): connect "פרטי משימה" CTA to S-5 TaskDetailsScreen
  final ValueChanged<String>? onOpenTaskDetails;

  @override
  State<OpsDashboardScreen> createState() => _OpsDashboardScreenState();
}

class _OpsDashboardScreenState extends State<OpsDashboardScreen> {
  int _tabIndex = 0;
  late List<_MockOpsIssue> _issues;
  int? _typeFilter;
  bool _severity4Plus = false;
  bool _mapOffline = false;
  int _tileErrors = 0;
  String? _highlightedId;
  Timer? _highlightTimer;
  final Map<String, GlobalKey> _cardKeys = {};

  @override
  void initState() {
    super.initState();
    _syncPreviewState(widget.previewState);
  }

  @override
  void didUpdateWidget(covariant OpsDashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.previewState != oldWidget.previewState ||
        widget.currentLanguageCode != oldWidget.currentLanguageCode) {
      _syncPreviewState(widget.previewState);
    }
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    super.dispose();
  }

  void _syncPreviewState(OpsDashboardPreviewState next) {
    final copy = _OpsCopy.forLanguage(widget.currentLanguageCode ?? 'he');
    _issues = List<_MockOpsIssue>.from(copy.initialIssues);
    _typeFilter = null;
    _severity4Plus = false;
    _mapOffline = next == OpsDashboardPreviewState.offlineMapNotice;
    _tileErrors = 0;
    _tabIndex = switch (next) {
      OpsDashboardPreviewState.statusQueueTab => 1,
      OpsDashboardPreviewState.metricsTab => 2,
      _ => 0,
    };

    if (next == OpsDashboardPreviewState.emptyFilterMatch) {
      _typeFilter = 4; // "אחר" + severity 4+ => 0 active open matches
      _severity4Plus = true;
    } else if (next == OpsDashboardPreviewState.urgentToggleActive) {
      _issues[2] = _issues[2].copyWith(isUrgent: true);
    }
  }

  bool get _hasActiveFilters => _typeFilter != null || _severity4Plus;

  void _clearFilters() {
    setState(() {
      _typeFilter = null;
      _severity4Plus = false;
    });
  }

  /// Tab 1 displays ONLY active open items (`received` and `planned`),
  /// excluding `fixed` items, sorted urgent-first.
  List<_MockOpsIssue> get _activeMapIssues {
    // TODO(integration): replace mock ops data and urgent toggle with ManagerDashboardController / Firestore stream
    final filtered = _issues.where((item) {
      if (item.status == IssueStatus.fixed) return false;
      if (_typeFilter != null && item.typeIndex != _typeFilter) return false;
      if (_severity4Plus && item.severity < 4) return false;
      return true;
    }).toList();

    filtered.sort((a, b) {
      if (a.isUrgent != b.isUrgent) return a.isUrgent ? -1 : 1;
      if (a.severity != b.severity) return b.severity.compareTo(a.severity);
      return b.priorityScore.compareTo(a.priorityScore);
    });
    return filtered;
  }

  void _toggleUrgent(String issueId) {
    // TODO(integration): replace mock ops data and urgent toggle with ManagerDashboardController / Firestore stream
    setState(() {
      final idx = _issues.indexWhere((e) => e.id == issueId);
      if (idx != -1) {
        _issues[idx] = _issues[idx].copyWith(
          isUrgent: !_issues[idx].isUrgent,
        );
      }
    });
  }

  void _onPinOrCardTap(_MockOpsIssue item, _OpsCopy copy, {bool scroll = false}) {
    if (scroll) {
      _highlightTimer?.cancel();
      setState(() => _highlightedId = item.id);
      _highlightTimer = Timer(const Duration(milliseconds: 1200), () {
        if (mounted) setState(() => _highlightedId = null);
      });
      final ctx = _cardKeys[item.id]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          alignment: 0.2,
        );
      }
    }
    _showIssueSheet(item.id, copy);
  }

  void _showIssueSheet(String issueId, _OpsCopy copy) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final current = _issues.firstWhere((e) => e.id == issueId);
          final colors = sheetContext.appColors;
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: colors.cardBorder,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Icon(current.icon, size: 22, color: colors.primaryInk),
                      Text(
                        current.typeLabel,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: colors.primaryInk,
                        ),
                      ),
                      SeverityLabel(severity: current.severity),
                      StatusChip(
                        status: current.status,
                        labelOverride: copy.statusLabel(current.status),
                      ),
                      if (current.isUrgent)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: ShapeDecoration(
                            color: colors.urgentBadge,
                            shape: StadiumBorder(
                              side: BorderSide(color: colors.urgentAccent),
                            ),
                          ),
                          child: Text(
                            copy.urgentBadge,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: colors.onUrgentBadge,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${current.areaLabel} · ${current.reportersCount} ${copy.reportersWord} · ${current.waitingDays} ${copy.waitingDaysWord}',
                    style: TextStyle(fontSize: 13, color: colors.mutedText),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    current.description,
                    style: TextStyle(
                      fontSize: 15,
                      color: colors.primaryInk,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SecondaryButton(
                    label: current.isUrgent
                        ? copy.clearUrgent
                        : copy.markUrgent,
                    icon: current.isUrgent
                        ? Icons.flag_outlined
                        : Icons.priority_high_rounded,
                    onPressed: () {
                      _toggleUrgent(current.id);
                      setSheetState(() {});
                    },
                  ),
                  const SizedBox(height: 10),
                  PrimaryButton(
                    label: copy.taskDetailsCta,
                    icon: Icons.open_in_new_rounded,
                    onPressed: () {
                      Navigator.pop(sheetContext);
                      widget.onOpenTaskDetails?.call(current.id);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _OpsCopy.forLanguage(lang);

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Bar
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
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
                      _S8CircleButton(
                        icon: isDark
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                        tooltip: isDark ? 'Light Mode' : 'Dark Mode',
                        onPressed: widget.onThemeModeToggle,
                      ),
                    ],
                  ),
                ),

                // 3-Tab Switcher (>= 48 px height, scale-safe)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: colors.surfaceCard,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _TabPillButton(
                            label: copy.liveMapTab,
                            selected: _tabIndex == 0,
                            onTap: () => setState(() => _tabIndex = 0),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _TabPillButton(
                            label: copy.statusQueueTab,
                            selected: _tabIndex == 1,
                            onTap: () => setState(() => _tabIndex = 1),
                          ),
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: _TabPillButton(
                            label: copy.metricsTab,
                            selected: _tabIndex == 2,
                            onTap: () => setState(() => _tabIndex = 2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                Expanded(
                  child: switch (_tabIndex) {
                    0 => _buildLiveMapTab(colors, copy),
                    1 => _buildStatusQueueTab(colors, copy),
                    _ => _buildMetricsTab(colors, copy),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 1: Live Map (received + planned only, S-6-synced type chips)
  // ---------------------------------------------------------------------------
  Widget _buildLiveMapTab(AppColors colors, _OpsCopy copy) {
    final items = _activeMapIssues;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < copy.typeFilters.length; i++) ...[
                ChoiceChip(
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  label: Text(copy.typeFilters[i]),
                  selected: _typeFilter == i,
                  selectedColor: colors.calmTint,
                  backgroundColor: colors.surfaceCard,
                  side: BorderSide(
                    color: _typeFilter == i
                        ? colors.calmAccent
                        : colors.cardBorder,
                  ),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _typeFilter == i
                        ? colors.onCalmTint
                        : colors.primaryInk,
                  ),
                  onSelected: (selected) => setState(
                    () => _typeFilter = selected ? i : null,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              FilterChip(
                materialTapTargetSize: MaterialTapTargetSize.padded,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                label: Text(copy.severity4Plus),
                selected: _severity4Plus,
                selectedColor: colors.urgentBadge,
                backgroundColor: colors.surfaceCard,
                side: BorderSide(
                  color: _severity4Plus
                      ? colors.urgentAccent
                      : colors.cardBorder,
                ),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: _severity4Plus
                      ? colors.onUrgentBadge
                      : colors.primaryInk,
                ),
                onSelected: (v) => setState(() => _severity4Plus = v),
              ),
              if (_hasActiveFilters) ...[
                const SizedBox(width: 8),
                ActionChip(
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  avatar: Icon(
                    Icons.clear_rounded,
                    size: 16,
                    color: colors.onUrgentBadge,
                  ),
                  backgroundColor: colors.urgentBadge,
                  side: BorderSide(color: colors.urgentAccent),
                  label: Text(
                    copy.clearFilters,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: colors.onUrgentBadge,
                    ),
                  ),
                  onPressed: _clearFilters,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),

        MapCard(
          height: 240,
          borderRadius: 24,
          isOffline: _mapOffline,
          offlineMessage: copy.offlineMapMessage,
          retryLabel: copy.retry,
          onRetry: () => setState(() {
            _mapOffline = false;
            _tileErrors = 0;
          }),
          child: FlutterMap(
            options: const MapOptions(
              initialCenter: LatLng(32.8195, 35.1748),
              initialZoom: 15.2,
            ),
            children: [
              osmTileLayer(
                errorTileCallback: (tile, error, stackTrace) {
                  _tileErrors++;
                  if (_tileErrors >= 4 && mounted && !_mapOffline) {
                    setState(() => _mapOffline = true);
                  }
                },
              ),
              MarkerLayer(
                markers: [
                  for (final item in items)
                    Marker(
                      point: item.point,
                      width: 48,
                      height: 48,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _onPinOrCardTap(item, copy, scroll: true),
                        child: Center(
                          child: Container(
                            width: item.isUrgent ? 36 : 30,
                            height: item.isUrgent ? 36 : 30,
                            padding: item.isUrgent
                                ? const EdgeInsets.all(2.5)
                                : EdgeInsets.zero,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: item.isUrgent
                                  ? colors.urgentAccent
                                  : Colors.transparent,
                              border: item.isUrgent
                                  ? Border.all(
                                      color: colors.canvas,
                                      width: 1.5,
                                    )
                                  : null,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: colors.severityColor(item.severity),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: colors.canvas,
                                  width: 2,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${item.severity}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: colors.onSeverityColor(item.severity),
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

        if (items.isEmpty)
          _S8EmptyFilterCard(
            message: copy.emptyFilterMatch,
            clearLabel: copy.clearFilters,
            onClear: _clearFilters,
          )
        else
          for (final item in items) ...[
            _OpsIssueCard(
              key: _cardKeys.putIfAbsent(item.id, GlobalKey.new),
              item: item,
              copy: copy,
              isHighlighted: _highlightedId == item.id,
              onTap: () => _onPinOrCardTap(item, copy),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 2: Status & Queue (No Map — mobile-first grouped status cards)
  // ---------------------------------------------------------------------------
  Widget _buildStatusQueueTab(AppColors colors, _OpsCopy copy) {
    final planned = _issues
        .where((e) => e.status == IssueStatus.planned)
        .toList();
    final fixed = _issues.where((e) => e.status == IssueStatus.fixed).toList();
    final received = _issues
        .where((e) => e.status == IssueStatus.received)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        _StatusSectionHeader(
          title: copy.sectionPlanned,
          count: planned.length,
          background: colors.statusPlanned.background,
          foreground: colors.statusPlanned.foreground,
          border: colors.statusPlanned.accent,
        ),
        const SizedBox(height: 8),
        for (final item in planned) ...[
          _OpsIssueCard(
            item: item,
            copy: copy,
            isHighlighted: false,
            onTap: () => _onPinOrCardTap(item, copy),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        _StatusSectionHeader(
          title: copy.sectionDoneWeek,
          count: fixed.length,
          background: colors.statusFixed.background,
          foreground: colors.statusFixed.foreground,
          border: colors.statusFixed.accent,
        ),
        const SizedBox(height: 8),
        for (final item in fixed) ...[
          _OpsIssueCard(
            item: item,
            copy: copy,
            isHighlighted: false,
            onTap: () => _onPinOrCardTap(item, copy),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 8),
        _StatusSectionHeader(
          title: copy.sectionReceivedUnworked,
          count: received.length,
          background: colors.statusReceived.background,
          foreground: colors.statusReceived.foreground,
          border: colors.statusReceived.accent,
        ),
        const SizedBox(height: 8),
        for (final item in received) ...[
          _OpsIssueCard(
            item: item,
            copy: copy,
            isHighlighted: false,
            onTap: () => _onPinOrCardTap(item, copy),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Tab 3: Metrics & Visual Charts
  // ---------------------------------------------------------------------------
  Widget _buildMetricsTab(AppColors colors, _OpsCopy copy) {
    final openIssues = _issues
        .where((e) => e.status != IssueStatus.fixed)
        .toList();
    final urgentCount = openIssues.where((e) => e.isUrgent).length;
    final fixedCount = _issues
        .where((e) => e.status == IssueStatus.fixed)
        .length;
    final avgWaiting = openIssues.isEmpty
        ? 0.0
        : openIssues.map((e) => e.waitingDays).reduce((a, b) => a + b) /
            openIssues.length;

    final typeCounts = List<int>.generate(
      copy.typeFilters.length,
      (i) => openIssues.where((e) => e.typeIndex == i).length,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
      children: [
        // 2-Column Responsive Grid Row 1
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _OpsMetricCard(
                  icon: Icons.folder_open_rounded,
                  title: copy.metricOpenByType,
                  value: '${openIssues.length}',
                  subtitle: copy.metricOpenSub,
                  accentBg: colors.calmTint,
                  accentFg: colors.onCalmTint,
                  accentBorder: colors.calmAccent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _OpsMetricCard(
                  icon: Icons.priority_high_rounded,
                  title: copy.metricUrgent,
                  value: '$urgentCount',
                  subtitle: copy.metricUrgentSub,
                  accentBg: colors.urgentBadge,
                  accentFg: colors.onUrgentBadge,
                  accentBorder: colors.urgentAccent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // 2-Column Responsive Grid Row 2
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _OpsMetricCard(
                  icon: Icons.task_alt_rounded,
                  title: copy.metricFixed7d,
                  value: '$fixedCount',
                  subtitle: copy.metricFixedSub,
                  accentBg: colors.statusFixed.background,
                  accentFg: colors.statusFixed.foreground,
                  accentBorder: colors.statusFixed.accent,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _OpsMetricCard(
                  icon: Icons.schedule_rounded,
                  title: copy.metricAvgWaiting,
                  value: avgWaiting.toStringAsFixed(1),
                  subtitle: copy.waitingDaysWord,
                  accentBg: colors.calmTint,
                  accentFg: colors.onCalmTint,
                  accentBorder: colors.calmAccent,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Chart 1: Open Issues by Type (Horizontal Bar Breakdown)
        _OpenByTypeChartCard(
          title: copy.chartOpenByTypeTitle,
          categories: copy.typeFilters,
          counts: typeCounts,
        ),
        const SizedBox(height: 14),

        // Chart 2: Weekly Trend (Incoming vs. Completed)
        _WeeklyTrendChartCard(
          title: copy.chartWeeklyTrendTitle,
          incomingLabel: copy.chartIncomingLabel,
          completedLabel: copy.chartCompletedLabel,
          dayLabels: copy.weekDaysShort,
          incomingValues: const [4, 6, 3, 5, 7, 4, 5],
          completedValues: const [3, 4, 4, 3, 5, 4, 4],
        ),
      ],
    );
  }
}

class _TabPillButton extends StatelessWidget {
  const _TabPillButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Material(
      color: selected ? colors.calmTint : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 14,
                fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                color: selected ? colors.onCalmTint : colors.mutedText,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusSectionHeader extends StatelessWidget {
  const _StatusSectionHeader({
    required this.title,
    required this.count,
    required this.background,
    required this.foreground,
    required this.border,
  });

  final String title;
  final int count;
  final Color background;
  final Color foreground;
  final Color border;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colors.primaryInk,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: ShapeDecoration(
            color: background,
            shape: StadiumBorder(side: BorderSide(color: border)),
          ),
          child: Text(
            '$count',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: foreground,
            ),
          ),
        ),
      ],
    );
  }
}

class _OpenByTypeChartCard extends StatelessWidget {
  const _OpenByTypeChartCard({
    required this.title,
    required this.categories,
    required this.counts,
  });

  final String title;
  final List<String> categories;
  final List<int> counts;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final maxVal = counts.fold<int>(1, (m, c) => c > m ? c : m);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colors.primaryInk,
            ),
          ),
          const SizedBox(height: 14),
          for (var i = 0; i < categories.length; i++) ...[
            Row(
              children: [
                Expanded(
                  flex: 4,
                  child: Text(
                    categories[i],
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: colors.primaryInk,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 5,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      height: 12,
                      color: colors.canvas,
                      alignment: AlignmentDirectional.centerStart,
                      child: FractionallySizedBox(
                        widthFactor: (counts[i] / maxVal).clamp(0.06, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: i == 0
                                ? colors.urgentAccent
                                : colors.calmAccent,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  width: 24,
                  child: Text(
                    '${counts[i]}',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryInk,
                    ),
                  ),
                ),
              ],
            ),
            if (i < categories.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

class _WeeklyTrendChartCard extends StatelessWidget {
  const _WeeklyTrendChartCard({
    required this.title,
    required this.incomingLabel,
    required this.completedLabel,
    required this.dayLabels,
    required this.incomingValues,
    required this.completedValues,
  });

  final String title;
  final String incomingLabel;
  final String completedLabel;
  final List<String> dayLabels;
  final List<int> incomingValues;
  final List<int> completedValues;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final maxVal = [
      ...incomingValues,
      ...completedValues,
    ].fold<int>(1, (m, v) => v > m ? v : m);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: colors.primaryInk,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _LegendDot(color: colors.urgentAccent, label: incomingLabel),
              _LegendDot(color: colors.calmAccent, label: completedLabel),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 120,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < dayLabels.length; i++)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Container(
                                width: 8,
                                height: (incomingValues[i] / maxVal) * 86,
                                decoration: BoxDecoration(
                                  color: colors.urgentAccent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(
                                width: 8,
                                height: (completedValues[i] / maxVal) * 86,
                                decoration: BoxDecoration(
                                  color: colors.calmAccent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          dayLabels[i],
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: colors.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: colors.primaryInk,
          ),
        ),
      ],
    );
  }
}

class _OpsIssueCard extends StatelessWidget {
  const _OpsIssueCard({
    super.key,
    required this.item,
    required this.copy,
    required this.isHighlighted,
    required this.onTap,
  });

  final _MockOpsIssue item;
  final _OpsCopy copy;
  final bool isHighlighted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final bg = isHighlighted
        ? (item.isUrgent ? colors.urgentBadge : colors.calmTint)
        : colors.surfaceCard;
    final border = (isHighlighted || item.isUrgent)
        ? colors.urgentAccent
        : colors.cardBorder;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: border,
          width: (isHighlighted || item.isUrgent) ? 1.5 : 1,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: colors.severityColor(item.severity),
                        shape: BoxShape.circle,
                        border: item.isUrgent
                            ? Border.all(
                                color: colors.urgentAccent,
                                width: 2.5,
                              )
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '${item.severity}',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: colors.onSeverityColor(item.severity),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.typeLabel,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: colors.primaryInk,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${item.areaLabel} · ${item.reportersCount} ${copy.reportersWord}',
                            style: TextStyle(
                              fontSize: 13,
                              color: colors.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: colors.mutedText),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    StatusChip(
                      status: item.status,
                      labelOverride: copy.statusLabel(item.status),
                    ),
                    if (item.isUrgent)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: ShapeDecoration(
                          color: colors.urgentBadge,
                          shape: StadiumBorder(
                            side: BorderSide(color: colors.urgentAccent),
                          ),
                        ),
                        child: Text(
                          copy.urgentBadge,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: colors.onUrgentBadge,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OpsMetricCard extends StatelessWidget {
  const _OpsMetricCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.accentBg,
    required this.accentFg,
    required this.accentBorder,
  });

  final IconData icon;
  final String title;
  final String value;
  final String subtitle;
  final Color accentBg;
  final Color accentFg;
  final Color accentBorder;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accentBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: accentBorder),
            ),
            child: Icon(icon, size: 20, color: accentFg),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: colors.primaryInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: colors.primaryInk,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: TextStyle(fontSize: 12, color: colors.mutedText),
          ),
        ],
      ),
    );
  }
}

class _S8EmptyFilterCard extends StatelessWidget {
  const _S8EmptyFilterCard({
    required this.message,
    required this.clearLabel,
    required this.onClear,
  });

  final String message;
  final String clearLabel;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        children: [
          Icon(Icons.filter_list_off_rounded, size: 36, color: colors.mutedText),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: colors.primaryInk,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: onClear,
              icon: const Icon(Icons.clear_rounded),
              label: Text(clearLabel),
            ),
          ),
        ],
      ),
    );
  }
}

class _S8CircleButton extends StatelessWidget {
  const _S8CircleButton({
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

@immutable
class _MockOpsIssue {
  const _MockOpsIssue({
    required this.id,
    required this.typeIndex,
    required this.typeLabel,
    required this.icon,
    required this.severity,
    required this.status,
    required this.areaLabel,
    required this.description,
    required this.reportersCount,
    required this.waitingDays,
    required this.priorityScore,
    required this.point,
    this.isUrgent = false,
  });

  final String id;
  final int typeIndex;
  final String typeLabel;
  final IconData icon;
  final int severity;
  final IssueStatus status;
  final String areaLabel;
  final String description;
  final int reportersCount;
  final int waitingDays;
  final int priorityScore;
  final LatLng point;
  final bool isUrgent;

  _MockOpsIssue copyWith({bool? isUrgent}) => _MockOpsIssue(
    id: id,
    typeIndex: typeIndex,
    typeLabel: typeLabel,
    icon: icon,
    severity: severity,
    status: status,
    areaLabel: areaLabel,
    description: description,
    reportersCount: reportersCount,
    waitingDays: waitingDays,
    priorityScore: priorityScore,
    point: point,
    isUrgent: isUrgent ?? this.isUrgent,
  );
}

class _OpsCopy {
  const _OpsCopy({
    required this.screenTitle,
    required this.liveMapTab,
    required this.statusQueueTab,
    required this.metricsTab,
    required this.typeFilters,
    required this.severity4Plus,
    required this.clearFilters,
    required this.statusReceived,
    required this.statusPlanned,
    required this.statusFixed,
    required this.sectionPlanned,
    required this.sectionDoneWeek,
    required this.sectionReceivedUnworked,
    required this.urgentBadge,
    required this.reportersWord,
    required this.waitingDaysWord,
    required this.markUrgent,
    required this.clearUrgent,
    required this.taskDetailsCta,
    required this.emptyFilterMatch,
    required this.offlineMapMessage,
    required this.retry,
    required this.metricOpenByType,
    required this.metricOpenSub,
    required this.metricUrgent,
    required this.metricUrgentSub,
    required this.metricFixed7d,
    required this.metricFixedSub,
    required this.metricAvgWaiting,
    required this.chartOpenByTypeTitle,
    required this.chartWeeklyTrendTitle,
    required this.chartIncomingLabel,
    required this.chartCompletedLabel,
    required this.weekDaysShort,
    required this.initialIssues,
  });

  final String screenTitle;
  final String liveMapTab;
  final String statusQueueTab;
  final String metricsTab;
  final List<String> typeFilters;
  final String severity4Plus;
  final String clearFilters;
  final String statusReceived;
  final String statusPlanned;
  final String statusFixed;
  final String sectionPlanned;
  final String sectionDoneWeek;
  final String sectionReceivedUnworked;
  final String urgentBadge;
  final String reportersWord;
  final String waitingDaysWord;
  final String markUrgent;
  final String clearUrgent;
  final String taskDetailsCta;
  final String emptyFilterMatch;
  final String offlineMapMessage;
  final String retry;
  final String metricOpenByType;
  final String metricOpenSub;
  final String metricUrgent;
  final String metricUrgentSub;
  final String metricFixed7d;
  final String metricFixedSub;
  final String metricAvgWaiting;
  final String chartOpenByTypeTitle;
  final String chartWeeklyTrendTitle;
  final String chartIncomingLabel;
  final String chartCompletedLabel;
  final List<String> weekDaysShort;
  final List<_MockOpsIssue> initialIssues;

  String statusLabel(IssueStatus status) => switch (status) {
    IssueStatus.received => statusReceived,
    IssueStatus.planned => statusPlanned,
    IssueStatus.fixed => statusFixed,
  };

  static _OpsCopy forLanguage(String code) => switch (code) {
    'ar' => const _OpsCopy(
      screenTitle: 'غرفة العمليات',
      liveMapTab: 'خريطة حية',
      statusQueueTab: 'الحالة والمهام',
      metricsTab: 'المؤشرات والرسوم',
      typeFilters: ['حفرة / طريق', 'رصيف مكسور', 'إنارة الشارع', 'نفايات / تقليم', 'أخرى'],
      severity4Plus: '4 فأعلى',
      clearFilters: 'مسح التصفية',
      statusReceived: 'تم الاستلام',
      statusPlanned: 'مخطط',
      statusFixed: 'تم الإصلاح',
      sectionPlanned: 'قيد المعالجة / مخطط',
      sectionDoneWeek: 'أُصلح هذا الأسبوع',
      sectionReceivedUnworked: 'تم الاستلام وبانتظار المعالجة',
      urgentBadge: 'عاجل',
      reportersWord: 'مُبلّغين',
      waitingDaysWord: 'أيام انتظار',
      markUrgent: 'تحديد كعاجل',
      clearUrgent: 'إلغاء العاجل',
      taskDetailsCta: 'تفاصيل المهمة',
      emptyFilterMatch: 'لا توجد أعطال مطابقة',
      offlineMapMessage: 'الخريطة غير متاحة دون اتصال — القائمة والمؤشرات متاحة',
      retry: 'إعادة المحاولة',
      metricOpenByType: 'بلاغات مفتوحة',
      metricOpenSub: 'نشطة حالياً',
      metricUrgent: 'عاجلة',
      metricUrgentSub: 'تتطلب معالجة فورية',
      metricFixed7d: 'أُصلحت خلال 7 أيام',
      metricFixedSub: 'مهام مغلقة هذا الأسبوع',
      metricAvgWaiting: 'متوسط أيام الانتظار',
      chartOpenByTypeTitle: 'البلاغات المفتوحة حسب النوع',
      chartWeeklyTrendTitle: 'الاتجاه الأسبوعي (واردة مقابل منجزة)',
      chartIncomingLabel: 'واردة',
      chartCompletedLabel: 'منجزة',
      weekDaysShort: ['أح', 'إث', 'ثل', 'أر', 'خم', 'جم', 'سب'],
      initialIssues: [
        _MockOpsIssue(
          id: 'ops-1',
          typeIndex: 0,
          typeLabel: 'حفرة / طريق',
          icon: Icons.add_road_rounded,
          severity: 5,
          status: IssueStatus.received,
          areaLabel: 'قرب المدرسة',
          description: 'حفرة عميقة بجانب ممر المشاة أمام المدرسة الابتدائية.',
          reportersCount: 14,
          waitingDays: 3,
          priorityScore: 94,
          point: LatLng(32.8191, 35.1744),
          isUrgent: true,
        ),
        _MockOpsIssue(
          id: 'ops-2',
          typeIndex: 2,
          typeLabel: 'إنارة الشارع',
          icon: Icons.lightbulb_outline_rounded,
          severity: 4,
          status: IssueStatus.planned,
          areaLabel: 'التقاطع الرئيسي',
          description: 'عمودا إنارة مطفآن في الشارع الرئيسي.',
          reportersCount: 6,
          waitingDays: 2,
          priorityScore: 78,
          point: LatLng(32.8203, 35.1757),
        ),
        _MockOpsIssue(
          id: 'ops-3',
          typeIndex: 1,
          typeLabel: 'رصيف مكسور',
          icon: Icons.alt_route_rounded,
          severity: 3,
          status: IssueStatus.received,
          areaLabel: 'قرب العيادة',
          description: 'بلاط مكسور يعيق مرور عربات الأطفال.',
          reportersCount: 3,
          waitingDays: 1,
          priorityScore: 64,
          point: LatLng(32.8184, 35.1763),
        ),
        _MockOpsIssue(
          id: 'ops-5',
          typeIndex: 4,
          typeLabel: 'أخرى — لافتة مائلة',
          icon: Icons.warning_amber_rounded,
          severity: 2,
          status: IssueStatus.received,
          areaLabel: 'الساحة العامة',
          description: 'لافتة مرور مائلة بحاجة إلى تثبيت.',
          reportersCount: 2,
          waitingDays: 2,
          priorityScore: 48,
          point: LatLng(32.8188, 35.1739),
        ),
        _MockOpsIssue(
          id: 'ops-4',
          typeIndex: 3,
          typeLabel: 'نفايات / تقليم',
          icon: Icons.park_outlined,
          severity: 2,
          status: IssueStatus.fixed,
          areaLabel: 'مدخل الحديقة',
          description: 'تمت إزالة أغصان الأشجار المتراكمة.',
          reportersCount: 2,
          waitingDays: 4,
          priorityScore: 40,
          point: LatLng(32.8208, 35.1736),
        ),
      ],
    ),
    'en' => const _OpsCopy(
      screenTitle: 'Ops Room',
      liveMapTab: 'Live Map',
      statusQueueTab: 'Status & Queue',
      metricsTab: 'Metrics & Charts',
      typeFilters: ['Pothole / Road', 'Broken sidewalk', 'Street light', 'Waste / Pruning', 'Other'],
      severity4Plus: '4+',
      clearFilters: 'Clear filters',
      statusReceived: 'Received',
      statusPlanned: 'Planned',
      statusFixed: 'Fixed',
      sectionPlanned: 'In Progress / Planned',
      sectionDoneWeek: 'Done This Week',
      sectionReceivedUnworked: 'Received & Unworked',
      urgentBadge: 'Urgent',
      reportersWord: 'reporters',
      waitingDaysWord: 'days waiting',
      markUrgent: 'Mark urgent',
      clearUrgent: 'Remove urgent',
      taskDetailsCta: 'Task details',
      emptyFilterMatch: 'No matching issues',
      offlineMapMessage: 'Map unavailable offline — list & metrics remain usable',
      retry: 'Retry',
      metricOpenByType: 'Open issues',
      metricOpenSub: 'Active across village',
      metricUrgent: 'Urgent',
      metricUrgentSub: 'Flagged for immediate action',
      metricFixed7d: 'Fixed in 7 days',
      metricFixedSub: 'Closed this week',
      metricAvgWaiting: 'Avg waiting days',
      chartOpenByTypeTitle: 'Open Issues by Type',
      chartWeeklyTrendTitle: 'Weekly Trend (Incoming vs. Completed)',
      chartIncomingLabel: 'Incoming',
      chartCompletedLabel: 'Completed',
      weekDaysShort: ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'],
      initialIssues: [
        _MockOpsIssue(
          id: 'ops-1',
          typeIndex: 0,
          typeLabel: 'Pothole / Road',
          icon: Icons.add_road_rounded,
          severity: 5,
          status: IssueStatus.received,
          areaLabel: 'Near School',
          description: 'Deep pothole next to the elementary school crosswalk.',
          reportersCount: 14,
          waitingDays: 3,
          priorityScore: 94,
          point: LatLng(32.8191, 35.1744),
          isUrgent: true,
        ),
        _MockOpsIssue(
          id: 'ops-2',
          typeIndex: 2,
          typeLabel: 'Street light',
          icon: Icons.lightbulb_outline_rounded,
          severity: 4,
          status: IssueStatus.planned,
          areaLabel: 'Main Junction',
          description: 'Two street lamps out along the main road.',
          reportersCount: 6,
          waitingDays: 2,
          priorityScore: 78,
          point: LatLng(32.8203, 35.1757),
        ),
        _MockOpsIssue(
          id: 'ops-3',
          typeIndex: 1,
          typeLabel: 'Broken sidewalk',
          icon: Icons.alt_route_rounded,
          severity: 3,
          status: IssueStatus.received,
          areaLabel: 'Near Clinic',
          description: 'Broken tiles blocking stroller access.',
          reportersCount: 3,
          waitingDays: 1,
          priorityScore: 64,
          point: LatLng(32.8184, 35.1763),
        ),
        _MockOpsIssue(
          id: 'ops-5',
          typeIndex: 4,
          typeLabel: 'Other — Tilted sign',
          icon: Icons.warning_amber_rounded,
          severity: 2,
          status: IssueStatus.received,
          areaLabel: 'Town Square',
          description: 'Crosswalk sign tilted and needs re-anchoring.',
          reportersCount: 2,
          waitingDays: 2,
          priorityScore: 48,
          point: LatLng(32.8188, 35.1739),
        ),
        _MockOpsIssue(
          id: 'ops-4',
          typeIndex: 3,
          typeLabel: 'Waste / Pruning',
          icon: Icons.park_outlined,
          severity: 2,
          status: IssueStatus.fixed,
          areaLabel: 'Park Entrance',
          description: 'Piled garden trimmings cleared from sidewalk.',
          reportersCount: 2,
          waitingDays: 4,
          priorityScore: 40,
          point: LatLng(32.8208, 35.1736),
        ),
      ],
    ),
    _ => const _OpsCopy(
      screenTitle: 'חדר בקרה',
      liveMapTab: 'מפה חיה',
      statusQueueTab: 'סטטוס ומשימות',
      metricsTab: 'מדדים וגרפים',
      typeFilters: ['כביש / בור', 'מדרכה שבורה', 'תאורת רחוב', 'גזם / ניקיון', 'אחר'],
      severity4Plus: '4 ומעלה',
      clearFilters: 'נקה סינון',
      statusReceived: 'התקבל',
      statusPlanned: 'מתוכנן',
      statusFixed: 'טופל',
      sectionPlanned: 'בטיפול / מתוכנן',
      sectionDoneWeek: 'טופל השבוע',
      sectionReceivedUnworked: 'התקבל וממתין לטיפול',
      urgentBadge: 'דחופה',
      reportersWord: 'מדווחים',
      waitingDaysWord: 'ימי המתנה',
      markUrgent: 'סמן כדחופה',
      clearUrgent: 'בטל דחופה',
      taskDetailsCta: 'פרטי משימה',
      emptyFilterMatch: 'אין תקלות מתאימות',
      offlineMapMessage: 'המפה אינה זמינה במצב לא מקוון — הרשימה והמדדים זמינים',
      retry: 'נסה שוב',
      metricOpenByType: 'פתוחות לפי סוג',
      metricOpenSub: 'תקלות פעילות ביישוב',
      metricUrgent: 'דחופות',
      metricUrgentSub: 'דורשות טיפול מיידי',
      metricFixed7d: 'טופלו ב-7 ימים',
      metricFixedSub: 'משימות שנסגרו השבוע',
      metricAvgWaiting: 'ממוצע ימי המתנה',
      chartOpenByTypeTitle: 'תקלות פתוחות לפי סוג',
      chartWeeklyTrendTitle: 'מגמה שבועית (נכנסות מול טופלו)',
      chartIncomingLabel: 'נכנסות',
      chartCompletedLabel: 'טופלו',
      weekDaysShort: ['א׳', 'ב׳', 'ג׳', 'ד׳', 'ה׳', 'ו׳', 'ש׳'],
      initialIssues: [
        _MockOpsIssue(
          id: 'ops-1',
          typeIndex: 0,
          typeLabel: 'כביש / בור',
          icon: Icons.add_road_rounded,
          severity: 5,
          status: IssueStatus.received,
          areaLabel: 'ליד בית הספר',
          description: 'בור עמוק בנתיב הימני סמוך למעבר החצייה של בית הספר היסודי.',
          reportersCount: 14,
          waitingDays: 3,
          priorityScore: 94,
          point: LatLng(32.8191, 35.1744),
          isUrgent: true,
        ),
        _MockOpsIssue(
          id: 'ops-2',
          typeIndex: 2,
          typeLabel: 'תאורת רחוב',
          icon: Icons.lightbulb_outline_rounded,
          severity: 4,
          status: IssueStatus.planned,
          areaLabel: 'הצומת המרכזי',
          description: 'שני פנסי רחוב כבויים לאורך הציר המרכזי.',
          reportersCount: 6,
          waitingDays: 2,
          priorityScore: 78,
          point: LatLng(32.8203, 35.1757),
        ),
        _MockOpsIssue(
          id: 'ops-3',
          typeIndex: 1,
          typeLabel: 'מדרכה שבורה',
          icon: Icons.alt_route_rounded,
          severity: 3,
          status: IssueStatus.received,
          areaLabel: 'ליד המרפאה',
          description: 'אבני מדרכה שקועות שמקשות על מעבר עגלות.',
          reportersCount: 3,
          waitingDays: 1,
          priorityScore: 64,
          point: LatLng(32.8184, 35.1763),
        ),
        _MockOpsIssue(
          id: 'ops-5',
          typeIndex: 4,
          typeLabel: 'אחר — תמרור עקום',
          icon: Icons.warning_amber_rounded,
          severity: 2,
          status: IssueStatus.received,
          areaLabel: 'כיכר היישוב',
          description: 'תמרור מעבר חצייה שהתכופף ודורש יישור.',
          reportersCount: 2,
          waitingDays: 2,
          priorityScore: 48,
          point: LatLng(32.8188, 35.1739),
        ),
        _MockOpsIssue(
          id: 'ops-4',
          typeIndex: 3,
          typeLabel: 'גזם / ניקיון',
          icon: Icons.park_outlined,
          severity: 2,
          status: IssueStatus.fixed,
          areaLabel: 'כניסה לפארק',
          description: 'ערימת גזם גדולה שפונתה מהמדרכה.',
          reportersCount: 2,
          waitingDays: 4,
          priorityScore: 40,
          point: LatLng(32.8208, 35.1736),
        ),
      ],
    ),
  };
}
