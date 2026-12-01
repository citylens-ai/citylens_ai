import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../locale_controller.dart';

/// Hebrew / Arabic switch. Used on S-1 and in the Drawer.
class LanguageToggle extends StatelessWidget {
  const LanguageToggle({super.key});

  static const _languageCodes = ['he', 'ar'];

  @override
  Widget build(BuildContext context) {
    final current = Localizations.localeOf(context).languageCode;

    return SegmentedButton<String>(
      showSelectedIcon: false,
      segments: [
        for (final code in _languageCodes)
          ButtonSegment(
            value: code,
            // Each language name is written in its own language,
            // so we read it from that language's .arb file.
            label: Text(lookupAppLocalizations(Locale(code)).languageNameNative),
          ),
      ],
      selected: {current},
      onSelectionChanged: (selection) => setAppLanguage(selection.first),
    );
  }
}
