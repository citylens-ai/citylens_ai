import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../locale_controller.dart';
import 'report.dart';
import 'new_report_controller.dart';
import 'report_repository.dart';
import '../../routes.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/language_menu_button.dart';
import 'report_classification_card.dart';
import 'report_location_card.dart';
import 'edit_report_view.dart';

/// S-6: a resident reports an issue with one photo (resident home, SF-2).
///
/// With a [Report] as route `arguments` (from S-7) it is the edit screen
/// instead ([EditReportView], FR-31).
class NewReportScreen extends StatelessWidget {
  const NewReportScreen({super.key});

  @override
  Widget build(BuildContext context) {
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

/// After "Send": sent, joined to an issue that is already known (SF-9), or
/// saved on the device until the connection returns.
class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.controller});

  final NewReportController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final result = controller.result!;
    final status = result.status.label(l10n);
    final count = result.reportersCount;
    final (icon, title, text) = switch (result.outcome) {
      SubmitOutcome.newIssue => (
        Icons.check_circle_outline,
        l10n.reportSentTitle,
        null,
      ),
      SubmitOutcome.joined => (
        Icons.group_outlined,
        l10n.reportJoinedTitle,
        l10n.reportJoinedText(status, count),
      ),
      SubmitOutcome.alreadyReported => (
        Icons.group_outlined,
        l10n.reportRepeatedTitle,
        l10n.reportRepeatedText(status, count),
      ),
      SubmitOutcome.savedOffline => (
        Icons.cloud_upload_outlined,
        l10n.reportSavedOffline,
        null,
      ),
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(icon, size: 64, color: theme.colorScheme.primary),
            const SizedBox(height: 12),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (text != null) ...[
              const SizedBox(height: 8),
              Text(
                text,
                style: theme.textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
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
