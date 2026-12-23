import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'session_controller.dart';
import 'session_limits.dart';

/// One sentence on the login screen that explains an automatic sign-out.
/// Shows nothing in every other case.
class SessionNotice extends StatelessWidget {
  const SessionNotice({super.key});

  @override
  Widget build(BuildContext context) {
    if (!SessionScope.of(context).signedOutForInactivity) {
      return const SizedBox.shrink();
    }
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colors.secondaryContainer,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, color: colors.onSecondaryContainer),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  AppLocalizations.of(context)
                      .signedOutInactive(inactivityDays),
                  style: Theme.of(context).textTheme.bodyLarge
                      ?.copyWith(color: colors.onSecondaryContainer),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
