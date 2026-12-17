import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../locale_controller.dart';
import '../theme.dart';

/// Compact, >= 48 px language switcher for Hebrew (default, RTL), Arabic (RTL),
/// and English (LTR).
class LanguageMenuButton extends StatelessWidget {
  const LanguageMenuButton({
    super.key,
    this.currentCode,
    this.onLanguageSelected,
  });

  /// Optional override for standalone UI sandbox previews.
  final String? currentCode;

  /// Optional override callback; defaults to [setAppLanguage].
  final ValueChanged<String>? onLanguageSelected;

  static const Map<String, String> _fallbackNames = {
    'he': 'עברית',
    'ar': 'العربية',
    'en': 'English',
  };

  static String _nativeName(BuildContext context, String code) {
    final hasAppL10n =
        Localizations.of<AppLocalizations>(context, AppLocalizations) != null;
    if (!hasAppL10n) return _fallbackNames[code] ?? code;
    return lookupAppLocalizations(Locale(code)).languageNameNative;
  }

  @override
  Widget build(BuildContext context) {
    final current = currentCode ?? Localizations.localeOf(context).languageCode;
    final colors = context.appColors;
    final foreground = IconTheme.of(context).color ?? colors.primaryInk;
    final l10n = Localizations.of<AppLocalizations>(context, AppLocalizations);

    return MenuAnchor(
      style: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(colors.surfaceCard),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: colors.cardBorder),
          ),
        ),
      ),
      menuChildren: [
        for (final code in appLanguageCodes)
          MenuItemButton(
            style: MenuItemButton.styleFrom(
              minimumSize: const Size(140, 48),
              foregroundColor: colors.primaryInk,
            ),
            onPressed: () =>
                (onLanguageSelected ?? setAppLanguage)(code),
            leadingIcon: SizedBox(
              width: 24,
              child: code == current
                  ? Icon(Icons.check, color: colors.calmAccent)
                  : null,
            ),
            child: Semantics(
              selected: code == current,
              child: Text(_nativeName(context, code)),
            ),
          ),
      ],
      builder: (context, controller, _) => Tooltip(
        message: l10n?.menuLanguage ?? 'Language',
        child: TextButton(
          style: TextButton.styleFrom(
            minimumSize: const Size(48, 48),
            foregroundColor: foreground,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          onPressed: () =>
              controller.isOpen ? controller.close() : controller.open(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.language, size: 20),
              const SizedBox(width: 6),
              Text(_nativeName(context, current)),
              const Icon(Icons.arrow_drop_down),
            ],
          ),
        ),
      ),
    );
  }
}
