import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';

/// On the photo of S-6: faces and plates are blurred on the device (FR-23).
/// Shown only with a photo that came out of the blur step. It names the step
/// and does not promise that every plate was found (R-3).
class PhotoBlurBadge extends StatelessWidget {
  const PhotoBlurBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: colors.surfaceCard,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.shield_outlined, size: 18, color: colors.primaryInk),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              AppLocalizations.of(context).photoBlurBadge,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: colors.primaryInk),
            ),
          ),
        ],
      ),
    );
  }
}
