import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../routes.dart';
import '../widgets/demo_snack_bar.dart';

/// S-3: drive mode. Almost empty on purpose: the driver must not be
/// distracted. One very large button and one button to end the drive.
class DriveModeScreen extends StatelessWidget {
  const DriveModeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.driveModeTitle),
        actions: [
          Icon(Icons.circle, size: 12, color: theme.colorScheme.primary),
          const SizedBox(width: 6),
          Text(l10n.driveActive, style: theme.textTheme.bodyLarge),
          const SizedBox(width: 16),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    children: [
                      Text(
                        l10n.captureEvery(mockCaptureEveryMeters),
                        style: theme.textTheme.bodyLarge,
                      ),
                      Text(
                        l10n.driveCounters(
                          mockCapturedCount,
                          mockDetectedCount,
                        ),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Expanded = takes all the free height (well over 1/3 of the
              // screen), so the driver can hit it without looking.
              Expanded(
                child: ElevatedButton(
                  onPressed: () =>
                      showDemoSnackBar(context, l10n.photoCaptured),
                  style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    textStyle: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  child: Text(l10n.captureNow, textAlign: TextAlign.center),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton(
                // Replace S-3 with S-4, so "finish" on S-4 returns to S-2.
                onPressed: () => Navigator.pushReplacementNamed(
                  context,
                  AppRoutes.detectionsReview,
                ),
                child: Text(l10n.endDrive),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
