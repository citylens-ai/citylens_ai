import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../location/location_service.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/notice_box.dart';
import '../close_task/issue_location_map.dart';
import 'new_report_controller.dart';
import 'coordinates_text.dart';
import 'location_picker_screen.dart';

/// S-6: where the issue is. The device location (FR-4), or a point the
/// resident marks on the map (FR-6). Without a device location the map is
/// the only way, and "Send" stays disabled until a point is marked (US-1).
class ReportLocationCard extends StatelessWidget {
  const ReportLocationCard({super.key, required this.controller});

  final NewReportController controller;

  Future<void> _pickOnMap(BuildContext context) async {
    final point = await LocationPickerScreen.open(
      context,
      initial: controller.point,
    );
    if (point != null) controller.setPointFromMap(point);
  }

  String _failureText(AppLocalizations l10n, LocationFailure failure) =>
      switch (failure) {
        LocationFailure.serviceDisabled => l10n.locationOff,
        LocationFailure.permissionDenied => l10n.locationDenied,
        LocationFailure.permissionDeniedForever => l10n.locationDeniedForever,
        LocationFailure.timeout ||
        LocationFailure.unavailable => l10n.locationUnavailable,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final editable = controller.step == ReportStep.ready;
    final point = controller.point;
    final failure = controller.locationFailure;
    final accuracy = controller.accuracyMeters;

    final List<Widget> children;
    if (controller.locating && point == null) {
      children = [NoticeBox(text: l10n.locating, isWorking: true)];
    } else if (point != null) {
      children = [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.location_on, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    controller.pointFromMap
                        ? l10n.locationFromMap
                        : controller.pointFromPhoto
                        ? l10n.locationFromPhoto
                        : l10n.locationDetected,
                    style: theme.textTheme.titleMedium,
                  ),
                  // No street name: we do not know it.
                  CoordinatesText(point),
                ],
              ),
            ),
          ],
        ),
        if (controller.mustConfirmPlace) ...[
          const SizedBox(height: 12),
          NoticeBox(text: l10n.confirmPlaceNotice, needsAttention: true),
        ] else if (controller.lowAccuracy && accuracy != null) ...[
          const SizedBox(height: 12),
          NoticeBox(
            text: l10n.locationLowAccuracy(accuracy.round()),
            needsAttention: true,
          ),
        ],
        const SizedBox(height: 12),
        // The key: a new point needs a new map, this one does not move.
        IssueLocationMap(
          key: ValueKey(point),
          lat: point.latitude,
          lng: point.longitude,
          height: 150,
        ),
        const SizedBox(height: 12),
        SecondaryButton(
          onPressed: editable ? () => _pickOnMap(context) : null,
          icon: Icons.edit_location_alt_outlined,
          label: controller.mustConfirmPlace
              ? l10n.confirmPlaceButton
              : l10n.changeLocation,
        ),
      ];
    } else if (failure != null) {
      children = [
        NoticeBox(
          text: _failureText(l10n, failure),
          icon: Icons.location_off,
          needsAttention: true,
        ),
        const SizedBox(height: 12),
        SecondaryButton(
          onPressed: editable ? () => _pickOnMap(context) : null,
          icon: Icons.map_outlined,
          label: l10n.chooseOnMap,
        ),
        Wrap(
          spacing: 8,
          children: [
            if (failure == LocationFailure.permissionDeniedForever)
              TextButton(
                onPressed: controller.location.openAppSettings,
                child: Text(l10n.openSettings),
              ),
            if (failure == LocationFailure.serviceDisabled)
              TextButton(
                onPressed: controller.location.openLocationSettings,
                child: Text(l10n.openSettings),
              ),
            TextButton(
              onPressed: controller.locating ? null : controller.locate,
              child: Text(l10n.tryAgain),
            ),
          ],
        ),
      ];
    } else {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}
