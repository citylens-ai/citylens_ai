import 'package:material_ui/material_ui.dart';

import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../routes.dart';
import '../../widgets/app_buttons.dart';

/// Under the daily route (S-2), in a build with drive mode: "Start drive", and
/// the findings that still wait for a review.
class DriveBar extends StatelessWidget {
  const DriveBar({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final box = AppServices.of(context).drive!.findings;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: ListenableBuilder(
          listenable: box,
          builder: (context, _) {
            final count = box.findings.length + box.waitingCount;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                if (count > 0)
                  SecondaryButton(
                    label: l10n.findingsWaiting(count),
                    icon: Icons.fact_check_outlined,
                    onPressed: () => Navigator.pushNamed(
                      context,
                      AppRoutes.detectionsReview,
                    ),
                  ),
                PrimaryButton(
                  label: l10n.startDrive,
                  icon: Icons.directions_car_outlined,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.driveMode),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
