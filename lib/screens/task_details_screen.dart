import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart';
import 'package:intl/intl.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';
import '../data/app_services.dart';
import '../l10n/app_localizations.dart';
import '../l10n/labels.dart';
import '../media/photo_processor.dart';
import '../models/issue.dart';
import '../models/photo.dart';
import '../theme.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_logo.dart';
import '../widgets/gradient_app_bar.dart';
import '../widgets/issue_location_map.dart';
import '../widgets/issue_type_icon.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/map_card.dart';
import '../widgets/navigate_button.dart';
import '../widgets/osm_layers.dart';
import '../widgets/priority_line.dart';
import '../widgets/severity_label.dart';

/// Mock preview states for S-5 (Task Details & Close) in the UI Sandbox.
enum TaskDetailsPreviewState {
  beforeAfterPhoto,
  afterPhotoCaptured,
  submitting,
  closed,
}

/// S-5: details of one task, and closing it (SF-5, FR-20, FR-21).
///
/// When [useMockPreview] is true (UI Sandbox), renders the redesigned S-5
/// layout using local mock state without touching Firestore or camera APIs.
class TaskDetailsScreen extends StatefulWidget {
  const TaskDetailsScreen({
    super.key,
    this.useMockPreview = false,
    this.previewState = TaskDetailsPreviewState.beforeAfterPhoto,
    this.currentLanguageCode,
    this.onLanguageSelected,
    this.onThemeModeToggle,
    this.onBack,
  });

  final bool useMockPreview;
  final TaskDetailsPreviewState previewState;
  final String? currentLanguageCode;
  final ValueChanged<String>? onLanguageSelected;
  // TODO(integration): connect theme mode toggle to persistent app settings
  final VoidCallback? onThemeModeToggle;
  final VoidCallback? onBack;

  /// How long we wait for the server after "Close task".
  static const sendTimeout = Duration(seconds: 5);

  @override
  State<TaskDetailsScreen> createState() => _TaskDetailsScreenState();
}

class _TaskDetailsScreenState extends State<TaskDetailsScreen> {
  String? _issueId;
  Stream<Issue?>? _issue;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.useMockPreview) return;
    // Created once: a new stream on every build would restart the listener.
    if (_issue == null) {
      final args = ModalRoute.of(context)?.settings.arguments;
      _issueId = args is String ? args : null;
      final id = _issueId;
      _issue = id == null
          ? Stream.value(null)
          : AppServices.of(context).issues.watchIssue(id);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.useMockPreview) {
      return _TaskDetailsMockPreview(
        previewState: widget.previewState,
        currentLanguageCode: widget.currentLanguageCode,
        onLanguageSelected: widget.onLanguageSelected,
        onThemeModeToggle: widget.onThemeModeToggle,
        onBack: widget.onBack,
      );
    }
    final l10n = AppLocalizations.of(context);
    return StreamBuilder<Issue?>(
      stream: _issue,
      builder: (context, snapshot) {
        final Widget body;
        if (snapshot.hasError) {
          body = _CenteredText(l10n.taskLoadError);
        } else if (snapshot.connectionState == ConnectionState.waiting) {
          body = const Center(child: CircularProgressIndicator());
        } else if (snapshot.data case final issue?) {
          body = _TaskDetails(issue: issue);
        } else {
          body = _CenteredText(l10n.taskNotFound);
        }
        return Scaffold(
          appBar: GradientAppBar(
            title: Text(l10n.taskDetailsTitle),
            actions: const [LanguageMenuButton()],
          ),
          body: body,
        );
      },
    );
  }
}

/// The details of a loaded issue, the "after" photo and the close button.
class _TaskDetails extends StatefulWidget {
  const _TaskDetails({required this.issue});

  final Issue issue;

  @override
  State<_TaskDetails> createState() => _TaskDetailsState();
}

class _TaskDetailsState extends State<_TaskDetails> {
  /// The photo of the first report; null while there is no photo id.
  Future<Photo?>? _original;
  String? _originalId;

  /// The "after" photo, once taken (JPEG bytes ready to save).
  Uint8List? _after;
  bool _closing = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadOriginal();
  }

  @override
  void didUpdateWidget(_TaskDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    _loadOriginal();
  }

  /// Reads the original photo once (again only if the issue's photo changes).
  void _loadOriginal() {
    final id = widget.issue.photoId;
    if (id == _originalId && (_original != null || id == null)) return;
    _originalId = id;
    _original = id == null ? null : AppServices.of(context).issues.getPhoto(id);
  }

  Future<void> _takeAfterPhoto() async {
    final l10n = AppLocalizations.of(context);
    final services = AppServices.of(context);
    Uint8List? original;
    try {
      original = (await _original)?.jpeg;
    } catch (_) {
      // No original photo (offline): the camera still opens (US-21).
    }
    if (!mounted) return;
    try {
      final jpeg = await services.takeAfterPhoto(context, original: original);
      if (jpeg != null && mounted) setState(() => _after = jpeg);
    } on PhotoProcessingException catch (e) {
      // Nothing was saved; the user takes the photo again (FR-23).
      debugPrint('After photo processing failed: $e');
      if (mounted) _showMessage(l10n.photoProcessingFailed);
    } catch (_) {
      if (mounted) _showMessage(l10n.cameraFailed);
    }
  }

  Future<void> _close() async {
    final after = _after;
    final user = AuthScope.of(context).user;
    if (after == null || user == null || _closing) return;
    final l10n = AppLocalizations.of(context);
    final issues = AppServices.of(context).issues;
    // Read before the await: after it the screen may be gone.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() => _closing = true);
    final close = issues.closeIssue(
      issueId: widget.issue.id,
      closedBy: user.uid,
      afterPhotoId: issues.newPhotoId(),
      jpeg: after,
    );
    bool sent;
    try {
      await close.timeout(TaskDetailsScreen.sendTimeout);
      sent = true;
    } on TimeoutException {
      // Offline: Firestore already saved the close on the phone and sends it
      // when the connection is back (US-7). Errors after this are logged.
      sent = false;
      unawaited(
        close.catchError(
          (Object e) => debugPrint('Close of ${widget.issue.id} failed: $e'),
        ),
      );
    } catch (e) {
      debugPrint('Close of ${widget.issue.id} failed: $e');
      if (!mounted) return;
      setState(() => _closing = false);
      _showMessage(l10n.closeFailed);
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(sent ? l10n.taskClosedSent : l10n.taskClosedPending),
      ),
    );
    if (navigator.canPop()) navigator.pop();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final issue = widget.issue;
    final languageCode = Localizations.localeOf(context).languageCode;
    final isOpen = issue.status != IssueStatus.fixed;

    final list = ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _IssueHeaderCard(issue: issue, languageCode: languageCode),
        if (!isOpen) ...[const SizedBox(height: 12), _ClosedCard(issue: issue)],
        const SizedBox(height: 12),
        _SectionCard(
          title: l10n.originalPhoto,
          child: _OriginalPhoto(photo: _original),
        ),
        if (isOpen) ...[
          const SizedBox(height: 12),
          _SectionCard(
            title: l10n.afterPhoto,
            child: _AfterPhoto(
              jpeg: _after,
              onTake: _closing ? null : _takeAfterPhoto,
            ),
          ),
        ],
        const SizedBox(height: 12),
        _SectionCard(
          title: l10n.map,
          child: IssueLocationMap(lat: issue.lat, lng: issue.lng),
        ),
        if (isOpen) ...[
          const SizedBox(height: 8),
          // FR-14 (SF-4): Waze or Google Maps to the task.
          NavigateButton(lat: issue.lat, lng: issue.lng),
        ],
      ],
    );

    if (!isOpen) return list;

    // The main action stays visible at the bottom.
    return Column(
      children: [
        Expanded(child: list),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton.icon(
                  // Disabled until the "after" photo is taken (FR-21).
                  onPressed: _after == null || _closing ? null : _close,
                  icon: _closing
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.task_alt),
                  label: Text(l10n.closeTask),
                ),
                if (_after == null) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.closeNeedsAfterPhoto,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The original photo: loading, the image, "no photo" or an error.
class _OriginalPhoto extends StatelessWidget {
  const _OriginalPhoto({required this.photo});

  final Future<Photo?>? photo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final photo = this.photo;
    if (photo == null) return _PhotoNote(l10n.noOriginalPhoto);
    return FutureBuilder<Photo?>(
      future: photo,
      builder: (context, snapshot) {
        if (snapshot.hasError) return _PhotoNote(l10n.originalPhotoLoadError);
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final jpeg = snapshot.data?.jpeg;
        if (jpeg == null) return _PhotoNote(l10n.noOriginalPhoto);
        return _PhotoImage(jpeg: jpeg, label: l10n.originalPhoto);
      },
    );
  }
}

/// The "after" photo once taken, or the button that opens the camera.
class _AfterPhoto extends StatelessWidget {
  const _AfterPhoto({required this.jpeg, required this.onTake});

  final Uint8List? jpeg;
  final VoidCallback? onTake;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final jpeg = this.jpeg;
    if (jpeg == null) {
      return OutlinedButton.icon(
        onPressed: onTake,
        icon: const Icon(Icons.photo_camera),
        label: Text(l10n.takeAfterPhoto),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PhotoImage(jpeg: jpeg, label: l10n.afterPhoto),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: onTake,
          icon: const Icon(Icons.refresh),
          label: Text(l10n.retakeAfterPhoto),
        ),
      ],
    );
  }
}

class _PhotoImage extends StatelessWidget {
  const _PhotoImage({required this.jpeg, required this.label});

  final Uint8List jpeg;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Image.memory(
        jpeg,
        height: 220,
        width: double.infinity,
        fit: BoxFit.cover,
        semanticLabel: label,
        // Bytes that are not a valid image show a note, not a crash.
        errorBuilder: (context, error, stack) =>
            _PhotoNote(AppLocalizations.of(context).originalPhotoLoadError),
      ),
    );
  }
}

class _PhotoNote extends StatelessWidget {
  const _PhotoNote(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(
          Icons.image_not_supported_outlined,
          color: theme.colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: theme.textTheme.bodyLarge)),
      ],
    );
  }
}

/// A card with a small title above its content.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

/// Shown when the issue is already fixed.
class _ClosedCard extends StatelessWidget {
  const _ClosedCard({required this.issue});

  final Issue issue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final closedAt = issue.closedAt;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Card(
      color: context.appColors.tealTint,
      child: ListTile(
        leading: Icon(Icons.task_alt, color: context.appColors.onTealTint),
        title: Text(l10n.taskAlreadyClosed, style: theme.textTheme.titleMedium),
        subtitle: closedAt == null
            ? null
            : Text(l10n.closedOn(DateFormat.yMd(locale).format(closedAt))),
      ),
    );
  }
}

class _CenteredText extends StatelessWidget {
  const _CenteredText(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
    );
  }
}

/// Type, severity pill, reporters, opening date, place and AI description.
class _IssueHeaderCard extends StatelessWidget {
  const _IssueHeaderCard({required this.issue, required this.languageCode});

  final Issue issue;
  final String languageCode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final appColors = context.appColors;
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final locale = Localizations.localeOf(context).toLanguageTag();

    Widget info(IconData icon, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Flexible(child: Text(text, style: muted)),
      ],
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: appColors.tealTint,
                  foregroundColor: appColors.onTealTint,
                  child: Icon(issue.type.icon),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        issue.type.label(l10n),
                        style: theme.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 4),
                      SeverityLabel(severity: issue.severity),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 6,
              children: [
                info(
                  Icons.people_outline,
                  l10n.reportersCount(issue.reportersCount),
                ),
                info(
                  Icons.event_outlined,
                  l10n.openedOn(DateFormat.yMd(locale).format(issue.createdAt)),
                ),
                info(Icons.schedule, l10n.openedDaysAgo(issue.waitingDays)),
              ],
            ),
            // FR-41 (SF-3): why this task has its priority. Open tasks only.
            if (issue.status != IssueStatus.fixed) ...[
              const SizedBox(height: 8),
              IssuePriorityLine(issue: issue),
            ],
            const Divider(height: 24),
            // place is optional (display only); real issues may not have it.
            if (issue.place case final place?) ...[
              info(Icons.location_on_outlined, place),
              const SizedBox(height: 8),
            ],
            Text(
              issue.descriptionFor(languageCode),
              style: theme.textTheme.bodyLarge,
            ),
          ],
        ),
      ),
    );
  }
}


/// Redesigned S-5 (Task Details & Close) presentation widget driven by local
/// mock state for the UI Sandbox.
class _TaskDetailsMockPreview extends StatefulWidget {
  const _TaskDetailsMockPreview({
    required this.previewState,
    this.currentLanguageCode,
    this.onLanguageSelected,
    this.onThemeModeToggle,
    this.onBack,
  });

  final TaskDetailsPreviewState previewState;
  final String? currentLanguageCode;
  final ValueChanged<String>? onLanguageSelected;
  final VoidCallback? onThemeModeToggle;
  final VoidCallback? onBack;

  @override
  State<_TaskDetailsMockPreview> createState() => _TaskDetailsMockPreviewState();
}

class _TaskDetailsMockPreviewState extends State<_TaskDetailsMockPreview> {
  late bool _hasAfterPhoto;
  late bool _submitting;
  late bool _closed;
  bool _showGhostOverlay = true;
  bool _mapOffline = false;
  int _tileErrors = 0;

  @override
  void initState() {
    super.initState();
    _syncState(widget.previewState);
  }

  @override
  void didUpdateWidget(covariant _TaskDetailsMockPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.previewState != oldWidget.previewState) {
      _syncState(widget.previewState);
    }
  }

  void _syncState(TaskDetailsPreviewState next) {
    _hasAfterPhoto = next != TaskDetailsPreviewState.beforeAfterPhoto;
    _submitting = next == TaskDetailsPreviewState.submitting;
    _closed = next == TaskDetailsPreviewState.closed;
    if (_closed) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final copy = _TaskDetailsCopy.forLanguage(
          widget.currentLanguageCode ?? 'he',
        );
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(copy.closedSnackbar)));
      });
    }
  }

  // TODO(integration): connect to takeAfterPhotoWithCamera & GhostCameraView
  void _mockCaptureAfterPhoto() {
    setState(() {
      _hasAfterPhoto = true;
      _closed = false;
    });
  }

  // TODO(integration): connect to IssueRepository.closeIssue & PhotoProcessor
  Future<void> _mockCloseTask(_TaskDetailsCopy copy) async {
    if (!_hasAfterPhoto || _submitting || _closed) return;
    setState(() => _submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _closed = true;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(copy.closedSnackbar)));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _TaskDetailsCopy.forLanguage(lang);

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Clean Top Bar
                  Row(
                    children: [
                      _S5CircleButton(
                        icon: Icons.arrow_back_rounded,
                        tooltip: copy.backTooltip,
                        onPressed:
                            widget.onBack ?? () => Navigator.maybePop(context),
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
                          currentCode: widget.currentLanguageCode,
                          onLanguageSelected: widget.onLanguageSelected,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _S5CircleButton(
                        icon: isDark
                            ? Icons.light_mode_rounded
                            : Icons.dark_mode_rounded,
                        tooltip: isDark ? 'Light Mode' : 'Dark Mode',
                        onPressed: widget.onThemeModeToggle,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // 2. Metadata Card (20 px)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: colors.surfaceCard,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: colors.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Icon(
                              Icons.add_road_rounded,
                              size: 22,
                              color: colors.primaryInk,
                            ),
                            Text(
                              copy.issueTitle,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: colors.primaryInk,
                              ),
                            ),
                            const SeverityLabel(severity: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: ShapeDecoration(
                                color: colors.urgentBadge,
                                shape: StadiumBorder(
                                  side: BorderSide(color: colors.urgentAccent),
                                ),
                              ),
                              child: Text(
                                copy.urgentLabel,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: colors.onUrgentBadge,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          children: [
                            _S5MetaItem(
                              icon: Icons.people_outline_rounded,
                              label: copy.reportersLabel,
                            ),
                            _S5MetaItem(
                              icon: Icons.calendar_today_outlined,
                              label: copy.openedDateLabel,
                            ),
                            _S5MetaItem(
                              icon: Icons.schedule_rounded,
                              label: copy.waitingDaysLabel,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        PriorityBreakdownText(
                          text: copy.priorityBreakdown,
                          isUrgent: true,
                        ),
                        const SizedBox(height: 12),
                        Divider(height: 1, color: colors.cardBorder),
                        const SizedBox(height: 12),
                        Text(
                          copy.descriptionText,
                          style: TextStyle(
                            fontSize: 15,
                            color: colors.primaryInk,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 3. Original Photo & Small Map (20 px)
                  Container(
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
                          copy.originalPhotoTitle,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: colors.primaryInk,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Container(
                            height: 160,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [colors.calmTint, colors.canvas],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: colors.cardBorder),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.add_road_rounded,
                                  size: 44,
                                  color: colors.primaryInk,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  copy.originalPhotoCaption,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: colors.mutedText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        // TODO(integration): connect task coordinates to NavigateButton & IssueLocationMap
                        MapCard(
                          height: 150,
                          borderRadius: 20,
                          isOffline: _mapOffline,
                          onRetry: () => setState(() {
                            _mapOffline = false;
                            _tileErrors = 0;
                          }),
                          child: FlutterMap(
                            options: const MapOptions(
                              initialCenter: LatLng(32.8191, 35.1744),
                              initialZoom: 16,
                              interactionOptions: InteractionOptions(
                                flags: InteractiveFlag.none,
                              ),
                            ),
                            children: [
                              osmTileLayer(
                                errorTileCallback: (tile, error, stackTrace) {
                                  _tileErrors++;
                                  if (_tileErrors >= 4 &&
                                      mounted &&
                                      !_mapOffline) {
                                    setState(() => _mapOffline = true);
                                  }
                                },
                              ),
                              MarkerLayer(
                                markers: [
                                  Marker(
                                    point: const LatLng(32.8191, 35.1744),
                                    width: 40,
                                    height: 40,
                                    alignment: Alignment.topCenter,
                                    child: Icon(
                                      Icons.location_on_rounded,
                                      size: 38,
                                      color: colors.urgentAccent,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        NavigateButton(
                          lat: 32.8191,
                          lng: 35.1744,
                          onPreviewTap: () {
                            // TODO(integration): connect to openNavigationApp
                            ScaffoldMessenger.of(context)
                              ..hideCurrentSnackBar()
                              ..showSnackBar(
                                SnackBar(content: Text(copy.mockNavigateToast)),
                              );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 4. Closure Section (20 px)
                  Container(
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
                          copy.closureTitle,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: colors.primaryInk,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (_hasAfterPhoto) ...[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              height: 170,
                              decoration: BoxDecoration(
                                color: colors.statusFixed.background,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: colors.statusFixed.accent,
                                ),
                              ),
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.check_circle_outline_rounded,
                                        size: 42,
                                        color: colors.statusFixed.foreground,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        copy.afterPhotoReady,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: colors.statusFixed.foreground,
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (_showGhostOverlay)
                                    IgnorePointer(
                                      child: Opacity(
                                        opacity: 0.32,
                                        child: Container(
                                          color: colors.calmTint,
                                          alignment: Alignment.center,
                                          child: Icon(
                                            Icons.add_road_rounded,
                                            size: 64,
                                            color: colors.primaryInk,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SecondaryButton(
                            label: copy.toggleGhostLabel,
                            icon: _showGhostOverlay
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            onPressed: () => setState(
                              () => _showGhostOverlay = !_showGhostOverlay,
                            ),
                          ),
                          const SizedBox(height: 10),
                        ],
                        SecondaryButton(
                          label: _hasAfterPhoto
                              ? copy.retakeAfterPhoto
                              : copy.takeAfterPhoto,
                          icon: Icons.photo_camera_outlined,
                          onPressed: (_submitting || _closed)
                              ? null
                              : _mockCaptureAfterPhoto,
                        ),
                        const SizedBox(height: 12),
                        if (!_hasAfterPhoto) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: colors.urgentBadge,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: colors.urgentAccent),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  size: 18,
                                  color: colors.onUrgentBadge,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    copy.afterPhotoHint,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: colors.onUrgentBadge,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        PrimaryButton(
                          label: _closed
                              ? copy.closedBadge
                              : _submitting
                              ? copy.closing
                              : copy.closeTaskCta,
                          icon: _closed
                              ? Icons.task_alt_rounded
                              : _submitting
                              ? null
                              : Icons.check_rounded,
                          isLoading: _submitting,
                          onPressed: (_hasAfterPhoto && !_submitting && !_closed)
                              ? () => _mockCloseTask(copy)
                              : null,
                        ),
                      ],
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

class _S5MetaItem extends StatelessWidget {
  const _S5MetaItem({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: colors.mutedText),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(fontSize: 13, color: colors.mutedText),
        ),
      ],
    );
  }
}

class _S5CircleButton extends StatelessWidget {
  const _S5CircleButton({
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

class _TaskDetailsCopy {
  const _TaskDetailsCopy({
    required this.backTooltip,
    required this.screenTitle,
    required this.issueTitle,
    required this.urgentLabel,
    required this.reportersLabel,
    required this.openedDateLabel,
    required this.waitingDaysLabel,
    required this.priorityBreakdown,
    required this.descriptionText,
    required this.originalPhotoTitle,
    required this.originalPhotoCaption,
    required this.mockNavigateToast,
    required this.closureTitle,
    required this.takeAfterPhoto,
    required this.retakeAfterPhoto,
    required this.afterPhotoReady,
    required this.toggleGhostLabel,
    required this.afterPhotoHint,
    required this.closeTaskCta,
    required this.closing,
    required this.closedBadge,
    required this.closedSnackbar,
  });

  final String backTooltip;
  final String screenTitle;
  final String issueTitle;
  final String urgentLabel;
  final String reportersLabel;
  final String openedDateLabel;
  final String waitingDaysLabel;
  final String priorityBreakdown;
  final String descriptionText;
  final String originalPhotoTitle;
  final String originalPhotoCaption;
  final String mockNavigateToast;
  final String closureTitle;
  final String takeAfterPhoto;
  final String retakeAfterPhoto;
  final String afterPhotoReady;
  final String toggleGhostLabel;
  final String afterPhotoHint;
  final String closeTaskCta;
  final String closing;
  final String closedBadge;
  final String closedSnackbar;

  static _TaskDetailsCopy forLanguage(String code) => switch (code) {
    'ar' => const _TaskDetailsCopy(
      backTooltip: 'رجوع',
      screenTitle: 'تفاصيل المهمة',
      issueTitle: 'حفرة / طريق',
      urgentLabel: 'عاجل',
      reportersLabel: '14 مُبلّغاً',
      openedDateLabel: 'فُتحت: 14/12/2026',
      waitingDaysLabel: 'انتظار 3 أيام',
      priorityBreakdown: 'عاجل · أولوية 94: خطورة 5 (50) · 14 مُبلّغاً (20) · قرب مدرسة (12) · مطر متوقع (12)',
      descriptionText: 'حفرة عميقة في المسار الأيمن بجانب ممر المشاة أمام المدرسة الابتدائية.',
      originalPhotoTitle: 'الصورة الأصلية',
      originalPhotoCaption: 'صورة البلاغ الأصلية',
      mockNavigateToast: 'جارٍ فتح الملاحة إلى المهمة (معاينة)',
      closureTitle: 'إغلاق المهمة',
      takeAfterPhoto: 'التقاط صورة "بعد"',
      retakeAfterPhoto: 'إعادة التقاط صورة "بعد"',
      afterPhotoReady: 'تم التقاط صورة "بعد"',
      toggleGhostLabel: 'إخفاء / إظهار الصورة',
      afterPhotoHint: 'يجب التقاط صورة "بعد" قبل إغلاق المهمة',
      closeTaskCta: 'إغلاق المهمة',
      closing: 'جارٍ الإغلاق…',
      closedBadge: 'تم إغلاق المهمة',
      closedSnackbar: 'تم إغلاق المهمة',
    ),
    'en' => const _TaskDetailsCopy(
      backTooltip: 'Back',
      screenTitle: 'Task Details',
      issueTitle: 'Pothole / Road',
      urgentLabel: 'Urgent',
      reportersLabel: '14 reporters',
      openedDateLabel: 'Opened: 14/12/2026',
      waitingDaysLabel: 'Waiting 3 days',
      priorityBreakdown: 'Urgent · Priority 94: Severity 5 (50) · 14 reporters (20) · Near school (12) · Rain tomorrow (12)',
      descriptionText: 'Deep pothole in the right lane next to the elementary school crosswalk.',
      originalPhotoTitle: 'Original photo',
      originalPhotoCaption: 'Original report photo',
      mockNavigateToast: 'Opening navigation to task (UI preview)',
      closureTitle: 'Close task',
      takeAfterPhoto: "Take 'after' photo",
      retakeAfterPhoto: "Retake 'after' photo",
      afterPhotoReady: "'After' photo captured",
      toggleGhostLabel: 'Hide / Show photo',
      afterPhotoHint: "Take an 'after' photo before closing the task",
      closeTaskCta: 'Close task',
      closing: 'Closing…',
      closedBadge: 'Task closed',
      closedSnackbar: 'Task closed',
    ),
    _ => const _TaskDetailsCopy(
      backTooltip: 'חזרה',
      screenTitle: 'פרטי משימה',
      issueTitle: 'כביש / בור',
      urgentLabel: 'דחופה',
      reportersLabel: '14 מדווחים',
      openedDateLabel: 'נפתחה: 14/12/2026',
      waitingDaysLabel: 'ממתינה 3 ימים',
      priorityBreakdown: 'דחופה · עדיפות 94: חומרה 5 (50) · 14 מדווחים (20) · ליד בית ספר (12) · גשם מחר (12)',
      descriptionText: 'בור עמוק בנתיב הימני סמוך למעבר החצייה של בית הספר היסודי.',
      originalPhotoTitle: 'תמונה מקורית',
      originalPhotoCaption: 'תמונת הדיווח המקורית',
      mockNavigateToast: 'פתיחת ניווט למשימה (תצוגה מקדימה)',
      closureTitle: 'סגירת משימה',
      takeAfterPhoto: "צלם תמונת 'אחרי'",
      retakeAfterPhoto: "צלם שוב תמונת 'אחרי'",
      afterPhotoReady: "תמונת 'אחרי' צולמה",
      toggleGhostLabel: 'הסתר / הצג תמונה',
      afterPhotoHint: "יש לצלם תמונת 'אחרי' לפני סגירת המשימה",
      closeTaskCta: 'סגור משימה',
      closing: 'סוגר משימה…',
      closedBadge: 'המשימה נסגרה',
      closedSnackbar: 'המשימה נסגרה',
    ),
  };
}
