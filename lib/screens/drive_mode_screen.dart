import 'package:material_ui/material_ui.dart';

import '../data/mock_data.dart';
import '../l10n/app_localizations.dart';
import '../routes.dart';
import '../theme.dart';
import '../widgets/demo_snack_bar.dart';

/// S-3: drive mode. A dark, high-contrast screen with almost nothing on it:
/// the driver must not be distracted. No language button on purpose.
///
/// Ending the drive must not happen by accident: the "End drive" button,
/// the AppBar back arrow and the system back gesture all ask first.
class DriveModeScreen extends StatelessWidget {
  const DriveModeScreen({super.key});

  /// Asks "End the drive?". On confirm, replaces S-3 with S-4, so "finish"
  /// on S-4 returns to S-2. On cancel, stays here.
  Future<void> _confirmEndDrive(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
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
      ),
    );
    if (confirmed != true || !context.mounted) return;
    Navigator.pushReplacementNamed(context, AppRoutes.detectionsReview);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = context.appColors;

    // PopScope(canPop: false) blocks every "go back" (AppBar arrow and the
    // system back gesture/button) and calls onPopInvokedWithResult instead,
    // so we can ask first.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmEndDrive(context);
      },
      child: Scaffold(
        backgroundColor: colors.navy,
        appBar: AppBar(
          backgroundColor: colors.navy,
          title: Text(l10n.driveModeTitle),
          actions: [
            Icon(Icons.circle, size: 14, color: colors.activeDot),
            const SizedBox(width: 6),
            Text(
              l10n.driveActive,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onNavy,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 16),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.driveCounters(mockCapturedCount, mockDetectedCount),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: colors.onNavy,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.captureEvery(mockCaptureEveryMeters),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: colors.onNavyMuted,
                  ),
                ),
                const SizedBox(height: 20),
                // Expanded = takes all the free height (well over 1/3 of the
                // screen), so the driver can hit it without looking.
                Expanded(
                  child: ElevatedButton(
                    onPressed: () =>
                        showDemoSnackBar(context, l10n.photoCaptured),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.amber,
                      foregroundColor: colors.onAmber,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(28),
                      ),
                      textStyle: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.photo_camera, size: 72),
                        const SizedBox(height: 12),
                        Text(l10n.captureNow, textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.onNavy,
                    side: BorderSide(
                      color: colors.onNavy.withValues(alpha: 0.6),
                      width: 1.5,
                    ),
                  ),
                  onPressed: () => _confirmEndDrive(context),
                  child: Text(l10n.endDrive),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
