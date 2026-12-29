import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../widgets/notice_box.dart';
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        liveRegion: true,
        child: NoticeBox(
          text: AppLocalizations.of(context).signedOutInactive(inactivityDays),
        ),
      ),
    );
  }
}
