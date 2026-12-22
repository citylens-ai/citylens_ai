import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import 'appearance_controller.dart';

/// The three appearance choices of the side menu, one per line, so long
/// texts also fit at 130%.
class AppearanceChoices extends StatelessWidget {
  const AppearanceChoices({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final choices = [
      (ThemeMode.light, Icons.light_mode, l10n.appearanceLight),
      (ThemeMode.dark, Icons.dark_mode, l10n.appearanceDark),
      (ThemeMode.system, Icons.phone_android, l10n.appearanceSystem),
    ];

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: appAppearance,
      // RadioGroup holds the selected value; each RadioListTile is one choice.
      builder: (context, current, _) => RadioGroup<ThemeMode>(
        groupValue: current,
        onChanged: (mode) => setAppearance(mode!),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                l10n.appearanceTitle,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            for (final (mode, icon, text) in choices)
              RadioListTile<ThemeMode>(
                value: mode,
                title: Text(text),
                secondary: Icon(icon),
              ),
          ],
        ),
      ),
    );
  }
}
