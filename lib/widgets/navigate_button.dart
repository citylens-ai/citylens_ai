import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../navigation/navigation_launcher.dart';
import '../theme.dart';

/// "Navigate to task": >= 48 px soft-edged button opening Waze or Google Maps
/// at [lat], [lng] (FR-14). Falls back to copying coordinates when unavailable.
class NavigateButton extends StatelessWidget {
  const NavigateButton({
    super.key,
    required this.lat,
    required this.lng,
    this.open = openNavigationApp,
    this.onPreviewTap,
  });

  final double lat;
  final double lng;

  /// Replaced in tests; the app uses [openNavigationApp].
  final OpenNavigation open;

  /// Optional callback for standalone UI Sandbox previews.
  final VoidCallback? onPreviewTap;

  Future<void> _navigate(BuildContext context) async {
    if (onPreviewTap != null) {
      onPreviewTap!();
      return;
    }
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (await open(lat, lng)) return;

    final coordinates = coordinatesText(lat, lng);
    messenger.showSnackBar(
      SnackBar(
        content: Text(l10n.navigationUnavailable(coordinates)),
        action: SnackBarAction(
          label: l10n.copyCoordinates,
          onPressed: () => Clipboard.setData(ClipboardData(text: coordinates)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);
    final colors = Theme.of(context).extension<AppColors>();
    final scheme = Theme.of(context).colorScheme;

    return OutlinedButton.icon(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        backgroundColor: colors?.surfaceCard ?? scheme.surface,
        foregroundColor: colors?.primaryInk ?? scheme.onSurface,
        side: BorderSide(
          color: colors?.cardBorder ?? scheme.outlineVariant,
          width: 1.5,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: () => _navigate(context),
      icon: const Icon(Icons.navigation_outlined),
      label: Text(l10n?.navigateToTask ?? 'נווט למשימה'),
    );
  }
}
