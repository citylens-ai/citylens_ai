import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../navigation/navigation_launcher.dart';

/// "Navigate to task": opens Waze or Google Maps at the task (FR-14).
/// When no app opens, shows the coordinates with a "Copy" action.
class NavigateButton extends StatelessWidget {
  const NavigateButton({
    super.key,
    required this.lat,
    required this.lng,
    this.open = openNavigationApp,
  });

  final double lat;
  final double lng;

  /// Replaced in tests; the app uses [openNavigationApp].
  final OpenNavigation open;

  Future<void> _navigate(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (await open(lat, lng)) return;

    final coordinates = coordinatesText(lat, lng);
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.navigationUnavailable(coordinates)),
        action: SnackBarAction(
          label: l10n.copyCoordinates,
          onPressed: () =>
              Clipboard.setData(ClipboardData(text: coordinates)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return OutlinedButton.icon(
      onPressed: () => _navigate(context),
      icon: const Icon(Icons.navigation),
      label: Text(l10n.navigateToTask),
    );
  }
}
