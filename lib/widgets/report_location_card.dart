import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../location/location_service.dart';
import '../report/new_report_controller.dart';
import '../screens/location_picker_screen.dart';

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

    if (controller.locating && point == null) {
      return Card(
        child: ListTile(
          leading: const SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          title: Text(l10n.locating),
        ),
      );
    }

    if (point != null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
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
                          : l10n.locationDetected,
                      style: theme.textTheme.bodyLarge,
                    ),
                    if (controller.lowAccuracy && accuracy != null)
                      Text(
                        l10n.locationLowAccuracy(accuracy.round()),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.error,
                        ),
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: editable ? () => _pickOnMap(context) : null,
                child: Text(l10n.changeLocation),
              ),
            ],
          ),
        ),
      );
    }

    if (failure == null) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_off, color: theme.colorScheme.error),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _failureText(l10n, failure),
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                ElevatedButton.icon(
                  onPressed: editable ? () => _pickOnMap(context) : null,
                  icon: const Icon(Icons.map_outlined),
                  label: Text(l10n.chooseOnMap),
                ),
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
          ],
        ),
      ),
    );
  }
}
