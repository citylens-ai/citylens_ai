import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../location/location_service.dart';
import '../../routes.dart';
import '../../theme.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/plain_header.dart';
import 'drive_camera.dart';
import 'drive_config.dart';
import 'drive_controller.dart';
import 'drive_motion.dart';
import 'findings_box.dart';

/// S-3: drive mode (SF-12, SF-13). Dark in both modes and almost empty: nothing may
/// take the driver's eyes off the road (R-9). No language button on purpose.
///
/// The phone takes photos by itself while the vehicle moves (FR-15). "Capture
/// now" works only while it is standing. Ending the drive asks first, also with Back (FR-32).
class DriveModeScreen extends StatefulWidget {
  const DriveModeScreen({super.key});

  @override
  State<DriveModeScreen> createState() => _DriveModeScreenState();
}

class _DriveModeScreenState extends State<DriveModeScreen>
    with WidgetsBindingObserver {
  DriveController? _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The services need `context`, so the controller is created here, once.
    _controller ??= DriveController(AppServices.of(context).drive!)..start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive) _controller?.pause();
    if (state == AppLifecycleState.resumed) _controller?.resume();
  }

  /// On "End drive", S-4 takes the place of S-3, so "finish" there returns to
  /// S-2. On "Cancel" the drive goes on.
  Future<void> _confirmEndDrive() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final l10n = AppLocalizations.of(dialogContext);
        return AlertDialog(
          title: Text(l10n.endDriveTitle),
          content: Text(l10n.endDriveMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l10n.endDrive),
            ),
          ],
        );
      },
    );
    if (confirmed != true || !mounted) return;
    Navigator.pushReplacementNamed(context, AppRoutes.detectionsReview);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller!;
    // PopScope(canPop: false) stops every "go back" (the arrow and the system
    // gesture) and calls onPopInvokedWithResult instead, so we can ask first.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmEndDrive();
      },
      child: Theme(
        data: buildDarkTheme(),
        child: Scaffold(
          body: SafeArea(
            top: false, // the header already handles the status bar
            child: Column(
              children: [
                PlainHeader(
                  title: AppLocalizations.of(context).driveModeTitle,
                  leading: BackButton(
                    onPressed: () => Navigator.maybePop(context),
                  ),
                  actions: const [],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    child: ListenableBuilder(
                      listenable: controller,
                      builder: (context, _) => _Body(
                        controller: controller,
                        onEnd: _confirmEndDrive,
                      ),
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

class _Body extends StatelessWidget {
  const _Body({required this.controller, required this.onEnd});

  final DriveController controller;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final view = _View(controller: controller);
    final button = _CaptureButton(controller: controller);
    final end = SecondaryButton(label: l10n.endDrive, onPressed: onEnd);
    return LayoutBuilder(
      builder: (context, box) {
        // A phone in a holder often lies on its side.
        if (box.maxWidth > box.maxHeight) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Expanded(child: view),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    Expanded(child: button),
                    end,
                  ],
                ),
              ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Expanded(child: view),
            // At least a third of the screen, to hit it without looking
            // (FR-16).
            SizedBox(
              height: MediaQuery.sizeOf(context).height * 0.36,
              child: button,
            ),
            end,
          ],
        );
      },
    );
  }
}

/// What the camera sees while the vehicle stands, else a calm picture; and the
/// numbers of this drive under it.
class _View extends StatelessWidget {
  const _View({required this.controller});

  final DriveController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = context.appColors;
    final box = controller.services.findings;
    final preview = controller.preview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: ColoredBox(
              color: preview == null ? colors.surfaceCard : Colors.black,
              child: Center(child: preview ?? _State(controller: controller)),
            ),
          ),
        ),
        if (preview != null)
          Text(
            controller.pauseReason == null
                ? l10n.driveActive
                : l10n.drivePaused,
            textAlign: TextAlign.center,
            style: text.titleMedium,
          ),
        Text(
          l10n.driveCounters(controller.photosTaken, box.findings.length),
          textAlign: TextAlign.center,
          style: text.titleLarge,
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            _status(l10n, controller),
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(color: colors.mutedText),
          ),
        ),
      ],
    );
  }

  static String _status(AppLocalizations l10n, DriveController controller) {
    final box = controller.services.findings;
    if (controller.lastPhotoFailed) return l10n.drivePhotoNotUsed;
    if (box.skippedCount > 0) return l10n.driveSkipped(box.skippedCount);
    if (box.isChecking) return l10n.driveChecking(box.waitingCount);
    return switch (box.last) {
      LastCheck.found => l10n.driveFound,
      LastCheck.noIssue => l10n.driveNoIssue,
      LastCheck.noAnswer => l10n.driveNoAnswer(box.waitingCount),
      null => l10n.driveSafety,
    };
  }
}

/// "Active" or "Paused", large enough to see with one look (FR-15).
class _State extends StatelessWidget {
  const _State({required this.controller});

  final DriveController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final colors = context.appColors;
    final isActive = controller.pauseReason == null;
    return Padding(
      padding: const EdgeInsets.all(12),
      // On a small phone everything gets a little smaller together.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isActive
                  ? Icons.directions_car_outlined
                  : controller.motion == DriveMotion.noSignal
                  ? Icons.gps_not_fixed
                  : Icons.pause_circle_outline,
              size: 56,
              color: isActive ? colors.activeDot : colors.calmAccent,
            ),
            const SizedBox(height: 8),
            Text(
              isActive ? l10n.driveActive : l10n.drivePaused,
              style: text.displaySmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            if (isActive)
              Text(
                l10n.captureEvery(metersPerPhoto.round()),
                style: text.titleMedium,
              ),
          ],
        ),
      ),
    );
  }
}

/// "Capture now" (FR-16). When it does not work it says why.
class _CaptureButton extends StatelessWidget {
  const _CaptureButton({required this.controller});

  final DriveController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = context.appColors;
    final text = Theme.of(context).textTheme;
    final block = controller.block;
    final reason = block == null ? null : _reason(l10n, block, controller);
    final help = _help(context, l10n);

    final Widget content;
    if (reason == null) {
      content = _fit(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.photo_camera, size: 64),
            const SizedBox(height: 8),
            Text(l10n.captureNow, textAlign: TextAlign.center),
          ],
        ),
      );
    } else {
      content = Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (block == CaptureBlock.takingPhoto)
            const CircularProgressIndicator()
          else
            const Icon(Icons.no_photography_outlined, size: 40),
          Text(
            reason,
            textAlign: TextAlign.center,
            style: text.titleMedium?.copyWith(color: colors.onCalmTint),
          ),
          ?help,
        ],
      );
    }
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(28),
    );
    if (reason == null) {
      return FilledButton(
        onPressed: controller.capture,
        style: FilledButton.styleFrom(
          backgroundColor: colors.amber,
          foregroundColor: colors.onAmber,
          shape: shape,
          textStyle: text.displaySmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        child: content,
      );
    }
    // Not a disabled button: its reason must be easy to read.
    return Material(
      color: colors.calmTint,
      shape: shape,
      child: IconTheme.merge(
        data: IconThemeData(color: colors.onCalmTint),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: content,
          ),
        ),
      ),
    );
  }

  /// The words stay on their two lines also on a small phone.
  static Widget _fit(Widget child) =>
      FittedBox(fit: BoxFit.scaleDown, child: child);

  static String _reason(
    AppLocalizations l10n,
    CaptureBlock block,
    DriveController controller,
  ) => switch (block) {
    CaptureBlock.cameraOpening => l10n.driveCameraOpening,
    CaptureBlock.cameraProblem =>
      controller.cameraProblem == DriveCameraProblem.noPermission
          ? l10n.cameraPermissionDenied
          : l10n.cameraFailed,
    CaptureBlock.noSignal => switch (controller.locationProblem) {
      LocationFailure.serviceDisabled => l10n.driveLocationOff,
      LocationFailure.permissionDenied ||
      LocationFailure.permissionDeniedForever => l10n.driveLocationDenied,
      _ => l10n.driveNoSignal,
    },
    CaptureBlock.moving => l10n.driveMoving,
    CaptureBlock.takingPhoto => l10n.processingPhoto,
    CaptureBlock.waitingForAi => l10n.driveWaitingForAi,
    CaptureBlock.dailyLimit => l10n.driveDailyLimit(
      controller.services.dailyLimit.max,
    ),
    CaptureBlock.aiQuota => l10n.driveAiQuota,
  };

  /// What the worker can do about it, or null when it is only waiting.
  Widget? _help(BuildContext context, AppLocalizations l10n) {
    final location = AppServices.of(context).location;
    return switch (controller.block) {
      CaptureBlock.cameraProblem
          when controller.cameraProblem == DriveCameraProblem.noPermission =>
        SecondaryButton(
          label: l10n.openSettings,
          onPressed: location.openAppSettings,
        ),
      CaptureBlock.cameraProblem => SecondaryButton(
        label: l10n.tryAgain,
        onPressed: controller.tryAgain,
      ),
      CaptureBlock.noSignal => switch (controller.locationProblem) {
        null => null,
        LocationFailure.serviceDisabled => SecondaryButton(
          label: l10n.openSettings,
          onPressed: location.openLocationSettings,
        ),
        LocationFailure.permissionDeniedForever => SecondaryButton(
          label: l10n.openSettings,
          onPressed: location.openAppSettings,
        ),
        _ => SecondaryButton(
          label: l10n.tryAgain,
          onPressed: controller.tryAgain,
        ),
      },
      CaptureBlock.waitingForAi when !controller.services.findings.isChecking =>
        SecondaryButton(
          label: l10n.checkAgain,
          onPressed: controller.services.findings.checkAgain,
        ),
      _ => null,
    };
  }
}
