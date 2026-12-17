import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_controller.dart';
import '../data/app_services.dart';
import '../l10n/app_localizations.dart';
import '../locale_controller.dart';
import '../models/report.dart';
import '../report/new_report_controller.dart';
import '../routes.dart';
import '../theme.dart';
import '../widgets/ai_badge.dart';
import '../widgets/ai_corner_frame.dart';
import '../widgets/app_buttons.dart';
import '../widgets/app_drawer.dart';
import '../widgets/app_logo.dart';
import '../widgets/gradient_app_bar.dart';
import '../widgets/language_menu_button.dart';
import '../widgets/map_card.dart';
import '../widgets/osm_layers.dart';
import '../widgets/report_classification_card.dart';
import '../widgets/report_location_card.dart';
import 'edit_report_view.dart';

/// Mock preview states for S-6 (New Report) in the UI Sandbox.
enum NewReportPreviewState {
  emptyCamera,
  blurringCompressing,
  aiAnalyzing,
  aiConfident,
  aiUnsure,
  aiUnavailable,
  noProblemOrError,
  noLocationFix,
  sentConfirmation,
  offlineQueued,
}

/// S-6: a resident reports an issue with one photo (resident home, SF-2).
///
/// With a [Report] as route `arguments` (from S-7) it is the edit screen
/// instead ([EditReportView], FR-31).
/// When [useMockPreview] is true (UI Sandbox), renders the redesigned soft-edged
/// S-6 layout using local mock state without touching controllers or services.
class NewReportScreen extends StatelessWidget {
  const NewReportScreen({
    super.key,
    this.useMockPreview = false,
    this.previewState = NewReportPreviewState.emptyCamera,
    this.currentLanguageCode,
    this.onLanguageSelected,
    this.onThemeModeToggle,
    this.onBack,
    this.onOpenLocationPicker,
    this.onMyReportsTap,
  });

  final bool useMockPreview;
  final NewReportPreviewState previewState;
  final String? currentLanguageCode;
  final ValueChanged<String>? onLanguageSelected;
  // TODO(integration): connect theme mode toggle to persistent app settings
  final VoidCallback? onThemeModeToggle;
  final VoidCallback? onBack;
  // TODO(integration): connect to LocationPickerScreen overlay
  final VoidCallback? onOpenLocationPicker;
  // TODO(integration): connect to S-7 MyReportsScreen
  final VoidCallback? onMyReportsTap;

  @override
  Widget build(BuildContext context) {
    if (useMockPreview) {
      return _NewReportMockPreview(
        previewState: previewState,
        currentLanguageCode: currentLanguageCode,
        onLanguageSelected: onLanguageSelected,
        onThemeModeToggle: onThemeModeToggle,
        onBack: onBack,
        onOpenLocationPicker: onOpenLocationPicker,
        onMyReportsTap: onMyReportsTap,
      );
    }
    final original = ModalRoute.of(context)?.settings.arguments;
    return original is Report
        ? EditReportView(original: original)
        : const _NewReportView();
  }
}

/// The new report: photo -> AI suggestion and location -> send.
/// All the logic is in [NewReportController]; this widget only shows it.
class _NewReportView extends StatefulWidget {
  const _NewReportView();

  @override
  State<_NewReportView> createState() => _NewReportViewState();
}

class _NewReportViewState extends State<_NewReportView> {
  NewReportController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The services need `context`, which is not ready in initState, so the
    // controller is created here, once.
    if (_controller != null) return;
    final services = AppServices.of(context);
    _controller = NewReportController(
      takePhotoFile: services.takeReportPhoto,
      processor: services.photoProcessor,
      classifier: services.classifier,
      location: services.location,
      reports: services.reports,
      // S-6 opens only for a signed-in resident (the route guard, FR-3).
      userId: AuthScope.read(context).user!.uid,
      languageCode: () => appLocale.value.languageCode,
    );
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = _controller!;

    return Scaffold(
      appBar: GradientAppBar(
        title: Text(l10n.newReportTitle),
        actions: const [LanguageMenuButton()],
      ),
      drawer: const AppDrawer(),
      // Rebuilds everything below each time the controller notifies.
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: switch (controller.step) {
            ReportStep.sent ||
            ReportStep.savedOffline => [_ResultCard(controller: controller)],
            _ => [
              _PhotoCard(controller: controller),
              if (controller.photo != null &&
                  controller.step != ReportStep.processing) ...[
                const SizedBox(height: 12),
                ReportClassificationCard(controller: controller),
                ReportLocationCard(controller: controller),
              ],
            ],
          },
        ),
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => _BottomBar(controller: controller),
      ),
    );
  }
}

/// The photo, or the button that takes it.
class _PhotoCard extends StatelessWidget {
  const _PhotoCard({required this.controller});

  final NewReportController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final photo = controller.photo;

    if (controller.step == ReportStep.processing) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                l10n.processingPhoto,
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    if (photo == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(
                Icons.photo_camera_outlined,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.takePhotoHint,
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: controller.takePhoto,
                icon: const Icon(Icons.photo_camera),
                label: Text(l10n.takePhoto),
              ),
            ],
          ),
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The blurred photo, the same bytes that will be saved.
          Image.memory(
            photo,
            height: 220,
            fit: BoxFit.cover,
            semanticLabel: l10n.photoOfReport,
            errorBuilder: (context, error, stack) => SizedBox(
              height: 220,
              child: Icon(Icons.broken_image_outlined, size: 48),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: controller.step == ReportStep.sending
                  ? null
                  : controller.takePhoto,
              icon: const Icon(Icons.replay),
              label: Text(l10n.retakePhoto),
            ),
          ),
        ],
      ),
    );
  }
}

/// After "Send": sent, or saved on the device until the connection returns.
class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.controller});

  final NewReportController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final sent = controller.step == ReportStep.sent;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              sent ? Icons.check_circle_outline : Icons.cloud_upload_outlined,
              size: 64,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 12),
            Text(
              sent ? l10n.reportSentTitle : l10n.reportSavedOffline,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: controller.reset,
              icon: const Icon(Icons.add_a_photo_outlined),
              label: Text(l10n.newReportTitle),
            ),
          ],
        ),
      ),
    );
  }
}

/// Error message, "Send report" and "My reports", always visible.
class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.controller});

  final NewReportController controller;

  String _message(AppLocalizations l10n, ReportError error) => switch (error) {
    ReportError.cameraDenied => l10n.cameraPermissionDenied,
    ReportError.cameraFailed => l10n.cameraFailed,
    ReportError.photoFailed => l10n.photoProcessingFailed,
    ReportError.sendFailed => l10n.sendFailed,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final error = controller.error;
    final step = controller.step;
    final sending = step == ReportStep.sending;
    final done = step == ReportStep.sent || step == ReportStep.savedOffline;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null) ...[
              // liveRegion: a screen reader reads the message at once.
              Semantics(
                liveRegion: true,
                child: Text(
                  _message(l10n, error),
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              if (error == ReportError.cameraDenied)
                TextButton(
                  onPressed: controller.location.openAppSettings,
                  child: Text(l10n.openSettings),
                ),
              const SizedBox(height: 8),
            ],
            if (!done)
              ElevatedButton.icon(
                // null = disabled. While sending it stays disabled, so a
                // second tap cannot send the report twice.
                onPressed: controller.canSend ? controller.submit : null,
                icon: sending
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: Text(sending ? l10n.sending : l10n.sendReport),
              ),
            TextButton(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.myReports),
              child: Text(l10n.myReportsTitle),
            ),
          ],
        ),
      ),
    );
  }
}


/// Redesigned S-6 (New Report) presentation widget driven by local mock state
/// for the UI Sandbox, supporting all 10 preview states + RTL/LTR + 130% scale.
class _NewReportMockPreview extends StatefulWidget {
  const _NewReportMockPreview({
    required this.previewState,
    this.currentLanguageCode,
    this.onLanguageSelected,
    this.onThemeModeToggle,
    this.onBack,
    this.onOpenLocationPicker,
    this.onMyReportsTap,
  });

  final NewReportPreviewState previewState;
  final String? currentLanguageCode;
  final ValueChanged<String>? onLanguageSelected;
  final VoidCallback? onThemeModeToggle;
  final VoidCallback? onBack;
  final VoidCallback? onOpenLocationPicker;
  final VoidCallback? onMyReportsTap;

  @override
  State<_NewReportMockPreview> createState() => _NewReportMockPreviewState();
}

class _NewReportMockPreviewState extends State<_NewReportMockPreview> {
  static const int _otherTypeIndex = 4;

  late NewReportPreviewState _state;
  int? _selectedTypeIndex;
  int _selectedSeverity = 3;
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _customTypeController = TextEditingController();
  bool _submitting = false;
  bool _mapOffline = false;
  int _tileErrors = 0;

  @override
  void initState() {
    super.initState();
    _applyPreviewState(widget.previewState);
  }

  @override
  void didUpdateWidget(covariant _NewReportMockPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.previewState != oldWidget.previewState ||
        widget.currentLanguageCode != oldWidget.currentLanguageCode) {
      _applyPreviewState(widget.previewState);
    }
  }

  void _applyPreviewState(NewReportPreviewState next) {
    _state = next;
    _submitting = false;
    final copy = _NewReportCopy.forLanguage(widget.currentLanguageCode ?? 'he');
    switch (next) {
      case NewReportPreviewState.aiConfident:
      case NewReportPreviewState.noLocationFix:
      case NewReportPreviewState.sentConfirmation:
      case NewReportPreviewState.offlineQueued:
        _selectedTypeIndex = 0;
        _selectedSeverity = 4;
        _descController.text = copy.mockAiDescription;
      case NewReportPreviewState.aiUnsure:
      case NewReportPreviewState.aiUnavailable:
        _selectedTypeIndex = null;
        _selectedSeverity = 3;
        _descController.clear();
      default:
        _selectedTypeIndex = null;
        _selectedSeverity = 3;
        _descController.clear();
    }
  }

  @override
  void dispose() {
    _descController.dispose();
    _customTypeController.dispose();
    super.dispose();
  }

  bool get _hasPhoto => _state != NewReportPreviewState.emptyCamera;

  bool get _isOtherMissing =>
      _selectedTypeIndex == _otherTypeIndex &&
      _customTypeController.text.trim().isEmpty;

  bool get _isProcessing =>
      _state == NewReportPreviewState.blurringCompressing ||
      _state == NewReportPreviewState.aiAnalyzing;

  bool get _canSend =>
      _hasPhoto &&
      !_isProcessing &&
      !_submitting &&
      !_isOtherMissing &&
      _state != NewReportPreviewState.noProblemOrError &&
      _state != NewReportPreviewState.sentConfirmation &&
      _state != NewReportPreviewState.offlineQueued;

  // TODO(integration): connect photo capture to takeReportPhoto + PhotoProcessor + Classifier
  Future<void> _mockCapturePhoto() async {
    setState(() => _state = NewReportPreviewState.blurringCompressing);
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    setState(() => _state = NewReportPreviewState.aiAnalyzing);
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (!mounted) return;
    setState(() => _applyPreviewState(NewReportPreviewState.aiConfident));
  }

  // TODO(integration): connect submit to NewReportController.submit & ReportRepository
  Future<void> _mockSubmit() async {
    if (!_canSend) return;
    setState(() => _submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _state = NewReportPreviewState.sentConfirmation;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final lang =
        widget.currentLanguageCode ??
        Localizations.localeOf(context).languageCode;
    final copy = _NewReportCopy.forLanguage(lang);

    return Scaffold(
      backgroundColor: colors.canvas,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Clean Top Row (Resident Home — no back button)
                    Row(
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
                        _S6CircleButton(
                          icon: isDark
                              ? Icons.light_mode_rounded
                              : Icons.dark_mode_rounded,
                          tooltip: isDark ? 'Light Mode' : 'Dark Mode',
                          onPressed: widget.onThemeModeToggle,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // 2. Soft 24 px Rounded Photo Capture / Preview Card
                    _buildPhotoSection(colors, copy),
                    const SizedBox(height: 16),

                    // 3. AI Suggestion Card (20 px)
                    _buildAiCard(colors, copy),
                    const SizedBox(height: 16),

                    // 4. Location Card (20 px)
                    _buildLocationCard(colors, copy),
                    const SizedBox(height: 18),

                    // Confirmation Banners (Sent / Offline Queued)
                    if (_state == NewReportPreviewState.sentConfirmation) ...[
                      _S6Banner(
                        icon: Icons.check_circle_outline_rounded,
                        text: copy.sentConfirmation,
                        background: colors.statusFixed.background,
                        foreground: colors.statusFixed.foreground,
                        border: colors.statusFixed.accent,
                      ),
                      const SizedBox(height: 14),
                    ] else if (_state == NewReportPreviewState.offlineQueued) ...[
                      _S6Banner(
                        icon: Icons.cloud_upload_outlined,
                        text: copy.offlineQueuedConfirmation,
                        background: colors.calmTint,
                        foreground: colors.onCalmTint,
                        border: colors.calmAccent,
                      ),
                      const SizedBox(height: 14),
                    ],

                    // 5. Bottom Actions
                    PrimaryButton(
                      label: _submitting ? copy.sending : copy.sendReport,
                      icon: _submitting ? null : Icons.send_rounded,
                      isLoading: _submitting,
                      onPressed: _canSend ? _mockSubmit : null,
                    ),
                    const SizedBox(height: 10),
                    SecondaryButton(
                      label: copy.myReports,
                      icon: Icons.list_alt_rounded,
                      onPressed: widget.onMyReportsTap,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPhotoSection(AppColors colors, _NewReportCopy copy) {
    final photoContent = !_hasPhoto
        ? Container(
            color: colors.calmTint.withValues(alpha: 0.4),
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: colors.calmTint,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.calmAccent),
                  ),
                  child: Icon(
                    Icons.photo_camera_outlined,
                    size: 28,
                    color: colors.onCalmTint,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  copy.takePhoto,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryInk,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  copy.privacyNote,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: colors.mutedText),
                ),
              ],
            ),
          )
        : Stack(
            fit: StackFit.expand,
            children: [
              // Simulated street-issue preview surface
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      colors.calmTint,
                      colors.surfaceCard,
                    ],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _state == NewReportPreviewState.noProblemOrError
                          ? Icons.no_photography_outlined
                          : Icons.add_road_rounded,
                      size: 48,
                      color: colors.primaryInk,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _state == NewReportPreviewState.noProblemOrError
                          ? copy.noProblemDetected
                          : copy.mockPhotoPreviewLabel,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colors.primaryInk,
                      ),
                    ),
                  ],
                ),
              ),
              if (_state == NewReportPreviewState.blurringCompressing)
                Container(
                  color: colors.surfaceCard.withValues(alpha: 0.88),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: colors.primaryInk),
                      const SizedBox(height: 12),
                      Text(
                        copy.blurringCompressing,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: colors.primaryInk,
                        ),
                      ),
                    ],
                  ),
                ),
              // Privacy badge + Retake button cleanly inset inside card
              PositionedDirectional(
                bottom: 14,
                start: 14,
                end: 14,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: ShapeDecoration(
                        color: colors.surfaceCard.withValues(alpha: 0.94),
                        shape: StadiumBorder(
                          side: BorderSide(color: colors.cardBorder),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            size: 15,
                            color: colors.primaryInk,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              copy.privacyBadgeShort,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: colors.primaryInk,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(
                      height: 48,
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.surfaceCard,
                          foregroundColor: colors.primaryInk,
                          side: BorderSide(color: colors.cardBorder),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _isProcessing ? null : _mockCapturePhoto,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(copy.retakePhoto),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );

    final frame = Material(
      color: colors.surfaceCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: colors.cardBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: !_hasPhoto ? _mockCapturePhoto : null,
        borderRadius: BorderRadius.circular(24),
        child: AspectRatio(
          aspectRatio: 4 / 3,
          child: photoContent,
        ),
      ),
    );

    return _state == NewReportPreviewState.aiConfident ||
            _state == NewReportPreviewState.aiAnalyzing
        ? AiCornerFrame(child: frame)
        : frame;
  }

  Widget _buildAiCard(AppColors colors, _NewReportCopy copy) {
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
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                copy.classificationTitle,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryInk,
                ),
              ),
              if (_state == NewReportPreviewState.aiConfident)
                AiBadge(label: copy.aiSuggestionBadge)
              else if (_state == NewReportPreviewState.aiUnsure)
                _S6StatusPill(
                  icon: Icons.help_outline_rounded,
                  label: '? ${copy.aiUnsureLabel}',
                  background: colors.urgentBadge,
                  foreground: colors.onUrgentBadge,
                  border: colors.urgentAccent,
                )
              else if (_state == NewReportPreviewState.aiUnavailable)
                _S6StatusPill(
                  icon: Icons.schedule_rounded,
                  label: copy.aiUnavailableLabel,
                  background: colors.calmTint,
                  foreground: colors.onCalmTint,
                  border: colors.calmAccent,
                ),
            ],
          ),
          if (_state == NewReportPreviewState.aiAnalyzing) ...[
            const SizedBox(height: 12),
            _S6Banner(
              icon: Icons.auto_awesome,
              text: copy.aiAnalyzing,
              background: colors.urgentBadge,
              foreground: colors.onUrgentBadge,
              border: colors.urgentAccent,
              showSpinner: true,
            ),
          ],
          if (_state == NewReportPreviewState.noProblemOrError) ...[
            const SizedBox(height: 12),
            _S6Banner(
              icon: Icons.warning_amber_rounded,
              text: copy.noProblemOrCameraError,
              background: colors.urgentBadge,
              foreground: colors.onUrgentBadge,
              border: colors.urgentAccent,
            ),
          ],
          const SizedBox(height: 14),
          Text(
            copy.issueTypeLabel,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colors.mutedText,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < copy.issueTypes.length; i++)
                ChoiceChip(
                  materialTapTargetSize: MaterialTapTargetSize.padded,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  label: Text(copy.issueTypes[i]),
                  selected: _selectedTypeIndex == i,
                  selectedColor: colors.calmTint,
                  backgroundColor: colors.canvas,
                  side: BorderSide(
                    color: _selectedTypeIndex == i
                        ? colors.calmAccent
                        : colors.cardBorder,
                  ),
                  labelStyle: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: _selectedTypeIndex == i
                        ? colors.onCalmTint
                        : colors.primaryInk,
                  ),
                  onSelected: (_) => setState(() => _selectedTypeIndex = i),
                ),
            ],
          ),
          // TODO(integration): pass custom issue type label to the report payload during backend integration
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: _selectedTypeIndex == _otherTypeIndex
                ? Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _customTypeController,
                          maxLength: 50,
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            hintText: copy.customTypeHint,
                            fillColor: colors.canvas,
                            filled: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                        if (_customTypeController.text.trim().isEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 2),
                            child: Text(
                              copy.customTypeRequiredHint,
                              style: TextStyle(
                                fontSize: 12,
                                color: colors.onUrgentBadge,
                              ),
                            ),
                          ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 16),
          Text(
            copy.severityLabel,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colors.mutedText,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var level = 1; level <= 5; level++) ...[
                if (level > 1) const SizedBox(width: 8),
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: _selectedSeverity == level,
                    label: '${copy.severityLabel} $level',
                    child: Material(
                      color: _selectedSeverity == level
                          ? colors.severityColor(level)
                          : colors.canvas,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: _selectedSeverity == level
                              ? colors.severityColor(level)
                              : colors.cardBorder,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => setState(() => _selectedSeverity = level),
                        borderRadius: BorderRadius.circular(14),
                        child: SizedBox(
                          height: 48,
                          child: Center(
                            child: Text(
                              '$level',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _selectedSeverity == level
                                    ? colors.onSeverityColor(level)
                                    : colors.primaryInk,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 16),
          Text(
            copy.descriptionLabel,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colors.mutedText,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _descController,
            maxLength: 120,
            maxLines: 3,
            minLines: 2,
            decoration: InputDecoration(
              hintText: copy.descriptionHint,
              fillColor: colors.canvas,
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(AppColors colors, _NewReportCopy copy) {
    final noFix = _state == NewReportPreviewState.noLocationFix;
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
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 20,
                color: colors.primaryInk,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  copy.locationTitle,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryInk,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (noFix) ...[
            _S6Banner(
              icon: Icons.location_off_outlined,
              text: copy.noLocationFixWarning,
              background: colors.urgentBadge,
              foreground: colors.onUrgentBadge,
              border: colors.urgentAccent,
            ),
            const SizedBox(height: 12),
          ] else ...[
            // TODO(integration): connect live GPS & location controller to MapCard
            MapCard(
              height: 156,
              borderRadius: 18,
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
                      if (_tileErrors >= 4 && mounted && !_mapOffline) {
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
            Text(
              copy.mockLocationLabel,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: colors.primaryInk,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '32.819100, 35.174400',
              textDirection: TextDirection.ltr,
              style: TextStyle(fontSize: 13, color: colors.mutedText),
            ),
            const SizedBox(height: 12),
          ],
          SecondaryButton(
            label: noFix ? copy.pickOnMap : copy.changeLocation,
            icon: Icons.edit_location_alt_outlined,
            onPressed: widget.onOpenLocationPicker,
          ),
        ],
      ),
    );
  }
}

class _S6CircleButton extends StatelessWidget {
  const _S6CircleButton({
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

class _S6StatusPill extends StatelessWidget {
  const _S6StatusPill({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
    required this.border,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: ShapeDecoration(
        color: background,
        shape: StadiumBorder(side: BorderSide(color: border)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: foreground),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _S6Banner extends StatelessWidget {
  const _S6Banner({
    required this.icon,
    required this.text,
    required this.background,
    required this.foreground,
    required this.border,
    this.showSpinner = false,
  });

  final IconData icon;
  final String text;
  final Color background;
  final Color foreground;
  final Color border;
  final bool showSpinner;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          if (showSpinner)
            SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: foreground,
              ),
            )
          else
            Icon(icon, size: 20, color: foreground),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NewReportCopy {
  const _NewReportCopy({
    required this.backTooltip,
    required this.screenTitle,
    required this.takePhoto,
    required this.retakePhoto,
    required this.privacyNote,
    required this.privacyBadgeShort,
    required this.mockPhotoPreviewLabel,
    required this.blurringCompressing,
    required this.classificationTitle,
    required this.aiSuggestionBadge,
    required this.aiAnalyzing,
    required this.aiUnsureLabel,
    required this.aiUnavailableLabel,
    required this.noProblemDetected,
    required this.noProblemOrCameraError,
    required this.issueTypeLabel,
    required this.issueTypes,
    required this.customTypeHint,
    required this.customTypeRequiredHint,
    required this.severityLabel,
    required this.descriptionLabel,
    required this.descriptionHint,
    required this.mockAiDescription,
    required this.locationTitle,
    required this.mockLocationLabel,
    required this.noLocationFixWarning,
    required this.changeLocation,
    required this.pickOnMap,
    required this.sendReport,
    required this.sending,
    required this.myReports,
    required this.sentConfirmation,
    required this.offlineQueuedConfirmation,
  });

  final String backTooltip;
  final String screenTitle;
  final String takePhoto;
  final String retakePhoto;
  final String privacyNote;
  final String privacyBadgeShort;
  final String mockPhotoPreviewLabel;
  final String blurringCompressing;
  final String classificationTitle;
  final String aiSuggestionBadge;
  final String aiAnalyzing;
  final String aiUnsureLabel;
  final String aiUnavailableLabel;
  final String noProblemDetected;
  final String noProblemOrCameraError;
  final String issueTypeLabel;
  final List<String> issueTypes;
  final String customTypeHint;
  final String customTypeRequiredHint;
  final String severityLabel;
  final String descriptionLabel;
  final String descriptionHint;
  final String mockAiDescription;
  final String locationTitle;
  final String mockLocationLabel;
  final String noLocationFixWarning;
  final String changeLocation;
  final String pickOnMap;
  final String sendReport;
  final String sending;
  final String myReports;
  final String sentConfirmation;
  final String offlineQueuedConfirmation;

  static _NewReportCopy forLanguage(String code) => switch (code) {
    'ar' => const _NewReportCopy(
      backTooltip: 'رجوع',
      screenTitle: 'بلاغ جديد',
      takePhoto: 'التقاط صورة',
      retakePhoto: 'إعادة التصوير',
      privacyNote: 'يتم تمويه الوجوه واللوحات على الجهاز',
      privacyBadgeShort: 'تم تمويه الوجوه واللوحات',
      mockPhotoPreviewLabel: 'معاينة الصورة الملتقطة',
      blurringCompressing: 'جارٍ تمويه وضغط الصورة…',
      classificationTitle: 'تفاصيل العطل',
      aiSuggestionBadge: 'اقتراح AI',
      aiAnalyzing: 'يتعرف الذكاء الاصطناعي على العطل…',
      aiUnsureLabel: 'غير متأكد — اختر النوع',
      aiUnavailableLabel: 'بانتظار التصنيف',
      noProblemDetected: 'لم يتم اكتشاف عطل في الصورة',
      noProblemOrCameraError: 'تعذر اكتشاف عطل أو الوصول للكاميرا. يمكنك التصوير مجدداً.',
      issueTypeLabel: 'نوع العطل',
      issueTypes: ['حفرة / طريق', 'رصيف مكسور', 'إنارة الشارع', 'نفايات / تقليم', 'أخرى'],
      customTypeHint: 'وضّح نوع العطل...',
      customTypeRequiredHint: 'يرجى كتابة نوع العطل للمتابعة',
      severityLabel: 'درجة الخطورة',
      descriptionLabel: 'وصف قصير',
      descriptionHint: 'صف المشكلة باختصار (حتى 120 حرفاً)',
      mockAiDescription: 'حفرة في الطريق بالقرب من ممر المشاة',
      locationTitle: 'الموقع',
      mockLocationLabel: 'الشارع الرئيسي، قرب المدرسة',
      noLocationFixWarning: 'تعذر تحديد موقع GPS — اختر الموقع على الخريطة',
      changeLocation: 'تغيير الموقع',
      pickOnMap: 'اختيار على الخريطة',
      sendReport: 'إرسال البلاغ',
      sending: 'جارٍ الإرسال…',
      myReports: 'بلاغاتي',
      sentConfirmation: 'تم إرسال البلاغ. شكراً لك!',
      offlineQueuedConfirmation: 'تم حفظ البلاغ على الجهاز وسيُرسل عند عودة الاتصال.',
    ),
    'en' => const _NewReportCopy(
      backTooltip: 'Back',
      screenTitle: 'New Report',
      takePhoto: 'Take photo',
      retakePhoto: 'Retake',
      privacyNote: 'Faces & license plates are blurred on-device',
      privacyBadgeShort: 'On-device privacy blur',
      mockPhotoPreviewLabel: 'Captured photo preview',
      blurringCompressing: 'Blurring & compressing photo…',
      classificationTitle: 'Issue details',
      aiSuggestionBadge: 'AI suggestion',
      aiAnalyzing: 'AI is identifying the issue…',
      aiUnsureLabel: 'Unsure — pick type',
      aiUnavailableLabel: 'Pending classification',
      noProblemDetected: 'No street issue detected',
      noProblemOrCameraError: 'No problem detected or camera permission denied. Please try again.',
      issueTypeLabel: 'Issue type',
      issueTypes: ['Pothole / Road', 'Broken sidewalk', 'Street light', 'Waste / Pruning', 'Other'],
      customTypeHint: 'Specify the issue type...',
      customTypeRequiredHint: 'Please enter the issue type to continue',
      severityLabel: 'Severity',
      descriptionLabel: 'Short description',
      descriptionHint: 'Briefly describe the issue (up to 120 chars)',
      mockAiDescription: 'Deep pothole near the crosswalk',
      locationTitle: 'Location',
      mockLocationLabel: 'Main St, near Elementary School',
      noLocationFixWarning: 'No GPS fix — please choose the location on the map',
      changeLocation: 'Change',
      pickOnMap: 'Pick on map',
      sendReport: 'Send report',
      sending: 'Sending…',
      myReports: 'My Reports',
      sentConfirmation: 'Report sent. Thank you!',
      offlineQueuedConfirmation: 'Report saved on device and will send when back online.',
    ),
    _ => const _NewReportCopy(
      backTooltip: 'חזרה',
      screenTitle: 'דיווח חדש',
      takePhoto: 'צלם תמונה',
      retakePhoto: 'צלם שוב',
      privacyNote: 'טשטוש פנים ולוחיות מתבצע במכשיר',
      privacyBadgeShort: 'פנים ולוחיות טושטשו במכשיר',
      mockPhotoPreviewLabel: 'תצוגה מקדימה של התמונה',
      blurringCompressing: 'מטשטש ודוחס את התמונה…',
      classificationTitle: 'פרטי התקלה',
      aiSuggestionBadge: 'הצעת AI',
      aiAnalyzing: 'ה-AI מזהה את התקלה…',
      aiUnsureLabel: 'בחרו סוג תקלה',
      aiUnavailableLabel: 'ממתין לסיווג',
      noProblemDetected: 'לא זוהתה תקלה בתמונה',
      noProblemOrCameraError: 'לא זוהתה תקלה או שאין הרשאת מצלמה. נסו לצלם שוב.',
      issueTypeLabel: 'סוג תקלה',
      issueTypes: ['כביש / בור', 'מדרכה שבורה', 'תאורת רחוב', 'גזם / ניקיון', 'אחר'],
      customTypeHint: 'פרטו את סוג התקלה...',
      customTypeRequiredHint: 'יש לפרט את סוג התקלה כדי לשלוח',
      severityLabel: 'חומרה',
      descriptionLabel: 'תיאור קצר',
      descriptionHint: 'תארו בקצרה את המפגע (עד 120 תווים)',
      mockAiDescription: 'בור עמוק בכביש ליד מעבר החצייה',
      locationTitle: 'מיקום',
      mockLocationLabel: 'הרחוב הראשי, ליד בית הספר',
      noLocationFixWarning: 'אין קליטת GPS — בחרו את המיקום על המפה',
      changeLocation: 'שינוי',
      pickOnMap: 'בחירה על המפה',
      sendReport: 'שלח דיווח',
      sending: 'שולח…',
      myReports: 'הדיווחים שלי',
      sentConfirmation: 'הדיווח נשלח. תודה!',
      offlineQueuedConfirmation: 'הדיווח נשמר במכשיר, ויישלח כשהחיבור יחזור.',
    ),
  };
}
