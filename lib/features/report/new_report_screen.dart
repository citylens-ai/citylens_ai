import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../locale_controller.dart';
import '../appearance/appearance_button.dart';
import 'report.dart';
import 'new_report_controller.dart';
import 'report_repository.dart';
import '../../routes.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/language_menu_button.dart';
import '../../widgets/message_card.dart';
import '../../widgets/plain_header.dart';
import 'report_classification_card.dart';
import 'report_location_card.dart';
import 'report_more_photos.dart';
import 'report_questions.dart';
import 'report_pending_card.dart';
import 'report_photo_area.dart';
import 'edit_report_view.dart';

/// S-6: report an issue with one to three photos (SF-2). The home screen of a
/// resident; crew and managers open it from the side menu (FR-75).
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
      pickPhotoFile: services.pickReportPhoto,
      isStillThere: (takenAt) async =>
          mounted && await askIsStillThere(context, takenAt),
      processor: services.photoProcessor,
      classifier: services.classifier,
      location: services.location,
      reports: services.reports,
      // S-6 opens only for a signed-in user (the route guard, FR-3).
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
      drawer: const AppDrawer(),
      body: Column(
        children: [
          PlainHeader(
            title: l10n.newReportTitle,
            leading: const DrawerButton(),
            actions: const [
              AppearanceButton(),
              LanguageMenuButton(iconOnly: true),
            ],
          ),
          Expanded(
            // Rebuilds everything below each time the controller notifies.
            child: ListenableBuilder(
              listenable: controller,
              builder: (context, _) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                children: switch (controller.step) {
                  ReportStep.sent || ReportStep.savedOffline => [
                    _ResultCard(controller: controller),
                  ],
                  _ => [
                    ReportPhotoArea(controller: controller),
                    const SizedBox(height: 6),
                    if (controller.photo != null &&
                        controller.step != ReportStep.processing) ...[
                      ReportMorePhotos(controller: controller),
                      ReportClassificationCard(controller: controller),
                      ReportLocationCard(controller: controller),
                    ] else ...[
                      // What comes next. Nothing to choose yet, and the
                      // location is not read before the photo.
                      ReportPendingCard(
                        icon: Icons.fact_check_outlined,
                        title: l10n.reportDetailsTitle,
                        text: l10n.detailsAfterPhoto,
                      ),
                      ReportPendingCard(
                        icon: Icons.location_on_outlined,
                        title: l10n.locationTitle,
                        text: l10n.locationAfterPhoto,
                      ),
                    ],
                  ],
                },
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => _BottomBar(controller: controller),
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

    return MessageCard(
      icon: icon,
      title: title,
      text: text,
      action: PrimaryButton(
        onPressed: controller.reset,
        icon: Icons.add_a_photo_outlined,
        label: l10n.newReportTitle,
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
    ReportError.galleryFailed => l10n.galleryFailed,
    ReportError.photoFailed => l10n.photoProcessingFailed,
    ReportError.sendFailed => l10n.sendFailed,
  };

  /// Asks first when the AI saw no issue, once (FR-74).
  Future<void> _send(BuildContext context) async {
    if (controller.shouldAskAboutNoIssue) {
      controller.noIssueAsked();
      if (!await askSendAnyway(context) || !context.mounted) return;
    }
    await controller.submit();
  }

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
              FilledButton.icon(
                // null = disabled. While sending it stays disabled, so a
                // second tap cannot send the report twice.
                onPressed: controller.canSend ? () => _send(context) : null,
                icon: sending
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: Text(sending ? l10n.sending : l10n.sendReport),
              ),
            TextButton.icon(
              onPressed: () =>
                  Navigator.pushNamed(context, AppRoutes.myReports),
              icon: const Icon(Icons.list_alt),
              label: Text(l10n.myReportsTitle),
            ),
          ],
        ),
      ),
    );
  }
}
