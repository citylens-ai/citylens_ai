import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';
import '../data/app_services.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../models/issue.dart';
import '../models/report.dart';
import '../routes.dart';
import '../theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_drawer.dart';
import '../widgets/app_logo.dart';
import '../widgets/gradient_app_bar.dart';
import '../widgets/issue_type_icon.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/status_chip.dart';

/// Mock preview states for S-7 (My Reports) in the UI Sandbox.
enum MyReportsPreviewState { activeList, offlineWaiting, empty }

/// S-7: the resident's own reports and their status (FR-7), from Firestore.
///
/// When [useMockPreview] is true (UI Sandbox), renders the redesigned soft-edged
/// S-7 layout using local mock reports without touching Firestore or auth.
class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({
    super.key,
    this.useMockPreview = false,
    this.previewState = MyReportsPreviewState.activeList,
    this.currentLanguageCode,
    this.onLanguageSelected,
    this.onThemeModeToggle,
    this.onBackToNewReport,
  });

  final bool useMockPreview;
  final MyReportsPreviewState previewState;
  final String? currentLanguageCode;
  final ValueChanged<String>? onLanguageSelected;
  // TODO(integration): connect theme mode toggle to persistent app settings
  final VoidCallback? onThemeModeToggle;
  // TODO(integration): connect to S-6 NewReportScreen route
  final VoidCallback? onBackToNewReport;

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  /// Created once: a new stream on every build would listen again each
  /// time the screen rebuilds.
  Stream<List<Report>>? _reports;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.useMockPreview) return;
    // S-7 opens only for a signed-in resident (the route guard, FR-3).
    _reports ??= AppServices.of(context).reports
        .watchMyReports(AuthScope.read(context).user!.uid);
  }

  void _openNewReport() {
    // Usually we came here from S-6, so just go back to it.
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.pushReplacementNamed(context, AppRoutes.newReport);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.useMockPreview) {
      return _MyReportsMockPreview(
        previewState: widget.previewState,
        currentLanguageCode: widget.currentLanguageCode,
        onLanguageSelected: widget.onLanguageSelected,
        onThemeModeToggle: widget.onThemeModeToggle,
        onBackToNewReport: widget.onBackToNewReport,
      );
    }
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: GradientAppBar(
        title: Text(l10n.myReportsTitle),
        actions: const [LanguageMenuButton()],
      ),
      drawer: const AppDrawer(),
      // StreamBuilder rebuilds the list each time the stream sends a new
      // list (a new report, or "waiting to send" cleared).
      body: StreamBuilder<List<Report>>(
        stream: _reports,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _Message(
              icon: Icons.cloud_off_outlined,
              text: l10n.reportsLoadError,
            );
          }
          final reports = snapshot.data;
          if (reports == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (reports.isEmpty) {
            return _Message(
              icon: Icons.inbox_outlined,
              text: l10n.noReportsYet,
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final report in reports)
                // Stable key: each card keeps its own issue listener.
                _ReportCard(key: ValueKey(report.id), report: report),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton.icon(
            onPressed: _openNewReport,
            icon: const Icon(Icons.add),
            label: Text(l10n.newReportTitle),
          ),
        ),
      ),
    );
  }
}

/// Empty list or load error: an icon and one line of text.
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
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
      ),
    );
  }
}

/// One report: type icon and name, description, date, and the status of
/// its issue (or "waiting to send" while it is only on this device).
class _ReportCard extends StatefulWidget {
  const _ReportCard({super.key, required this.report});

  final Report report;

  @override
  State<_ReportCard> createState() => _ReportCardState();
}

class _ReportCardState extends State<_ReportCard> {
  /// Day.month, like "12.11" in the wireframes.
  static final DateFormat _dateFormat = DateFormat('d.M');

  Stream<Issue?>? _issue;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _issue ??= AppServices.of(context).issues.watchIssue(widget.report.issueId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final muted = theme.colorScheme.onSurfaceVariant;
    final report = widget.report;

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: appColors.tealTint,
          foregroundColor: appColors.onTealTint,
          child: Icon(report.type.icon),
        ),
        title: Text(
          report.type.label(l10n),
          style: theme.textTheme.titleMedium,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The resident's own text may be in another language than the
              // UI. It can be empty (the description is optional).
              if (report.description.isNotEmpty) ...[
                Text(
                  bidiIsolate(report.description),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
              ],
              // Wrap: the chip moves under the date at 130% text.
              Wrap(
                spacing: 12,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: muted,
                      ),
                      const SizedBox(width: 4),
                      Text(_dateFormat.format(report.createdAt)),
                    ],
                  ),
                  if (report.waitingToSend)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.cloud_upload_outlined,
                          size: 18,
                          color: muted,
                        ),
                        const SizedBox(width: 4),
                        // Flexible: the text wraps instead of overflowing.
                        Flexible(child: Text(l10n.waitingToSend)),
                      ],
                    )
                  else
                    StreamBuilder<Issue?>(
                      stream: _issue,
                      builder: (context, snapshot) {
                        // No chip until the issue is read: better nothing
                        // than a wrong status.
                        final status = snapshot.data?.status;
                        return status == null
                            ? const SizedBox.shrink()
                            : StatusChip(status: status);
                      },
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}


@immutable
class _MockReportItem {
  const _MockReportItem({
    required this.id,
    required this.icon,
    required this.title,
    required this.dateLabel,
    required this.areaLabel,
    required this.description,
    required this.status,
    this.waitingToSend = false,
  });

  final String id;
  final IconData icon;
  final String title;
  final String dateLabel;
  final String areaLabel;
  final String description;
  final IssueStatus status;
  final bool waitingToSend;
}

/// Redesigned S-7 (My Reports) presentation widget driven by local mock data.
class _MyReportsMockPreview extends StatelessWidget {
  const _MyReportsMockPreview({
    required this.previewState,
    this.currentLanguageCode,
    this.onLanguageSelected,
    this.onThemeModeToggle,
    this.onBackToNewReport,
  });

  final MyReportsPreviewState previewState;
  final String? currentLanguageCode;
  final ValueChanged<String>? onLanguageSelected;
  final VoidCallback? onThemeModeToggle;
  final VoidCallback? onBackToNewReport;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang =
        currentLanguageCode ?? Localizations.localeOf(context).languageCode;
    final copy = _MyReportsCopy.forLanguage(lang);

    // TODO(integration): replace mock reports list with resident reports repository/controller
    final List<_MockReportItem> items = switch (previewState) {
      MyReportsPreviewState.empty => const [],
      MyReportsPreviewState.offlineWaiting => [
        copy.mockItems.first,
        copy.mockItems[1],
        copy.mockItems[2],
      ],
      MyReportsPreviewState.activeList => copy.mockItems,
    };

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Row(
                    children: [
                      _S7CircleButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: copy.backToNewReport,
                        onPressed:
                            onBackToNewReport ??
                            () => Navigator.maybePop(context),
                      ),
                      const SizedBox(width: 10),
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
                          currentCode: currentLanguageCode,
                          onLanguageSelected: onLanguageSelected,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _S7CircleButton(
                        icon: isDark
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                        tooltip: isDark ? 'Light Mode' : 'Dark Mode',
                        onPressed: onThemeModeToggle,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? _S7EmptyState(
                          message: copy.emptyMessage,
                          ctaLabel: copy.newReportCta,
                          onNewReport: onBackToNewReport,
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                          itemCount: items.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 12),
                          itemBuilder: (_, index) => _MockReportCard(
                            item: items[index],
                            copy: copy,
                          ),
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

class _MockReportCard extends StatelessWidget {
  const _MockReportCard({required this.item, required this.copy});

  final _MockReportItem item;
  final _MyReportsCopy copy;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: colors.calmTint,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: colors.calmAccent.withValues(alpha: 0.6),
                  ),
                ),
                child: Icon(
                  item.icon,
                  size: 22,
                  color: colors.onCalmTint,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colors.primaryInk,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.dateLabel} · ${item.areaLabel}',
                      style: TextStyle(
                        fontSize: 13,
                        color: colors.mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.description,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              color: colors.primaryInk,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (item.waitingToSend)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: ShapeDecoration(
                    color: colors.urgentBadge,
                    shape: StadiumBorder(
                      side: BorderSide(color: colors.urgentAccent),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.cloud_upload_outlined,
                        size: 14,
                        color: colors.onUrgentBadge,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          copy.waitingToSend,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: colors.onUrgentBadge,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else
                StatusChip(
                  status: item.status,
                  labelOverride: copy.statusLabel(item.status),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _S7EmptyState extends StatelessWidget {
  const _S7EmptyState({
    required this.message,
    required this.ctaLabel,
    this.onNewReport,
  });

  final String message;
  final String ctaLabel;
  final VoidCallback? onNewReport;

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
                  Icons.inbox_outlined,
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
              const SizedBox(height: 20),
              PrimaryButton(
                label: ctaLabel,
                icon: Icons.add_a_photo_outlined,
                onPressed: onNewReport,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _S7CircleButton extends StatelessWidget {
  const _S7CircleButton({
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
            width: 44,
            height: 44,
            child: Icon(icon, size: 20, color: colors.primaryInk),
          ),
        ),
      ),
    );
  }
}

class _MyReportsCopy {
  const _MyReportsCopy({
    required this.screenTitle,
    required this.backToNewReport,
    required this.waitingToSend,
    required this.emptyMessage,
    required this.newReportCta,
    required this.statusReceived,
    required this.statusPlanned,
    required this.statusFixed,
    required this.mockItems,
  });

  final String screenTitle;
  final String backToNewReport;
  final String waitingToSend;
  final String emptyMessage;
  final String newReportCta;
  final String statusReceived;
  final String statusPlanned;
  final String statusFixed;
  final List<_MockReportItem> mockItems;

  String statusLabel(IssueStatus status) => switch (status) {
    IssueStatus.received => statusReceived,
    IssueStatus.planned => statusPlanned,
    IssueStatus.fixed => statusFixed,
  };

  static _MyReportsCopy forLanguage(String code) => switch (code) {
    'ar' => const _MyReportsCopy(
      screenTitle: 'بلاغاتي',
      backToNewReport: 'بلاغ جديد',
      waitingToSend: 'بانتظار الإرسال',
      emptyMessage: 'لم ترسل أي بلاغات بعد',
      newReportCta: 'بلاغ جديد',
      statusReceived: 'تم الاستلام',
      statusPlanned: 'مخطط',
      statusFixed: 'تم الإصلاح',
      mockItems: [
        _MockReportItem(
          id: 'r-105',
          icon: Icons.warning_amber_rounded,
          title: 'أخرى — لافتة مرور مائلة',
          dateLabel: 'اليوم، 10:15',
          areaLabel: 'قرب المدرسة',
          description: 'لافتة ممر المشاة مائلة وتحتاج إلى تثبيت عاجل.',
          status: IssueStatus.received,
          waitingToSend: true,
        ),
        _MockReportItem(
          id: 'r-104',
          icon: Icons.add_road_rounded,
          title: 'حفرة / طريق',
          dateLabel: 'اليوم، 08:30',
          areaLabel: 'الشارع الرئيسي',
          description: 'حفرة عميقة في المسار الأيمن قرب التقاطع.',
          status: IssueStatus.received,
        ),
        _MockReportItem(
          id: 'r-103',
          icon: Icons.lightbulb_outline_rounded,
          title: 'إنارة الشارع',
          dateLabel: 'أمس، 20:45',
          areaLabel: 'شارع الزيتون',
          description: 'عمود إنارة مطفأ منذ مساء أمس.',
          status: IssueStatus.planned,
        ),
        _MockReportItem(
          id: 'r-102',
          icon: Icons.alt_route_rounded,
          title: 'رصيف مكسور',
          dateLabel: 'قبل يومين',
          areaLabel: 'قرب العيادة',
          description: 'بلاط مكسور على الرصيف يعيق عربات الأطفال.',
          status: IssueStatus.planned,
        ),
        _MockReportItem(
          id: 'r-101',
          icon: Icons.park_outlined,
          title: 'نفايات / تقليم',
          dateLabel: 'قبل 4 أيام',
          areaLabel: 'ساحة الحديقة',
          description: 'أغصان مقلمة متراكمة عند مدخل الحديقة.',
          status: IssueStatus.fixed,
        ),
      ],
    ),
    'en' => const _MyReportsCopy(
      screenTitle: 'My Reports',
      backToNewReport: 'New Report',
      waitingToSend: 'Waiting to send',
      emptyMessage: "You haven't sent any reports yet",
      newReportCta: 'New Report',
      statusReceived: 'Received',
      statusPlanned: 'Planned',
      statusFixed: 'Fixed',
      mockItems: [
        _MockReportItem(
          id: 'r-105',
          icon: Icons.warning_amber_rounded,
          title: 'Other — Tilted street sign',
          dateLabel: 'Today, 10:15',
          areaLabel: 'Near School',
          description: 'Crosswalk sign is tilted after yesterday wind.',
          status: IssueStatus.received,
          waitingToSend: true,
        ),
        _MockReportItem(
          id: 'r-104',
          icon: Icons.add_road_rounded,
          title: 'Pothole / Road',
          dateLabel: 'Today, 08:30',
          areaLabel: 'Main Street',
          description: 'Deep pothole in the right lane near the junction.',
          status: IssueStatus.received,
        ),
        _MockReportItem(
          id: 'r-103',
          icon: Icons.lightbulb_outline_rounded,
          title: 'Street light',
          dateLabel: 'Yesterday, 20:45',
          areaLabel: 'Olive St',
          description: 'Two street lamps are out along the block.',
          status: IssueStatus.planned,
        ),
        _MockReportItem(
          id: 'r-102',
          icon: Icons.alt_route_rounded,
          title: 'Broken sidewalk',
          dateLabel: '2 days ago',
          areaLabel: 'Near Clinic',
          description: 'Cracked paving tiles blocking stroller access.',
          status: IssueStatus.planned,
        ),
        _MockReportItem(
          id: 'r-101',
          icon: Icons.park_outlined,
          title: 'Waste / Pruning',
          dateLabel: '4 days ago',
          areaLabel: 'Park Entrance',
          description: 'Piled garden trimmings cleared from sidewalk.',
          status: IssueStatus.fixed,
        ),
      ],
    ),
    _ => const _MyReportsCopy(
      screenTitle: 'הדיווחים שלי',
      backToNewReport: 'דיווח חדש',
      waitingToSend: 'ממתין לשליחה',
      emptyMessage: 'עדיין לא שלחתם דיווחים',
      newReportCta: 'דיווח חדש',
      statusReceived: 'התקבל',
      statusPlanned: 'מתוכנן',
      statusFixed: 'טופל',
      mockItems: [
        _MockReportItem(
          id: 'r-105',
          icon: Icons.warning_amber_rounded,
          title: 'אחר — תמרור עקום',
          dateLabel: 'היום, 10:15',
          areaLabel: 'ליד בית הספר',
          description: 'תמרור מעבר החצייה התכופף ודורש יישור מהיר.',
          status: IssueStatus.received,
          waitingToSend: true,
        ),
        _MockReportItem(
          id: 'r-104',
          icon: Icons.add_road_rounded,
          title: 'כביש / בור',
          dateLabel: 'היום, 08:30',
          areaLabel: 'הרחוב הראשי',
          description: 'בור עמוק בנתיב הימני סמוך לצומת המרכזי.',
          status: IssueStatus.received,
        ),
        _MockReportItem(
          id: 'r-103',
          icon: Icons.lightbulb_outline_rounded,
          title: 'תאורת רחוב',
          dateLabel: 'אתמול, 20:45',
          areaLabel: 'רחוב הזית',
          description: 'שני פנסי רחוב כבויים מאז אתמול בערב.',
          status: IssueStatus.planned,
        ),
        _MockReportItem(
          id: 'r-102',
          icon: Icons.alt_route_rounded,
          title: 'מדרכה שבורה',
          dateLabel: 'לפני יומיים',
          areaLabel: 'ליד המרפאה',
          description: 'אבני מדרכה שקועות שמקשות על מעבר עגלות.',
          status: IssueStatus.planned,
        ),
        _MockReportItem(
          id: 'r-101',
          icon: Icons.park_outlined,
          title: 'גזם / ניקיון',
          dateLabel: 'לפני 4 ימים',
          areaLabel: 'כניסה לפארק',
          description: 'ערימת גזם גדולה שפונתה מהמדרכה.',
          status: IssueStatus.fixed,
        ),
      ],
    ),
  };
}
