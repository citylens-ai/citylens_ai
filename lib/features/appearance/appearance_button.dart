import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'appearance_controller.dart';

/// Switches between light and dark (S-1, next to the language button).
/// The icon shows the mode a tap leads to. "Follow the phone" is in the side
/// menu, where all three choices are.
class AppearanceButton extends StatelessWidget {
  const AppearanceButton({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // What is on screen now, also when the app follows the phone.
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return IconButton(
      color: IconTheme.of(context).color,
      tooltip: isDark ? l10n.switchToLight : l10n.switchToDark,
      // The old icon fades into the new one.
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        child: Icon(
          isDark ? Icons.light_mode : Icons.dark_mode,
          key: ValueKey(isDark),
        ),
      ),
      onPressed: () => setAppearance(isDark ? ThemeMode.light : ThemeMode.dark),
    );
  }
}
