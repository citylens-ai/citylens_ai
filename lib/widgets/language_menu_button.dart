import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../locale_controller.dart';
import '../theme.dart';

/// Compact language switch: shows the current language and opens a small
/// dropdown menu with all app languages. Used on S-1 and in AppBar actions.
///
/// MenuAnchor is a Material widget that "anchors" a menu to its child:
/// [builder] draws the button, [menuChildren] are the items, and the
/// [MenuController] opens and closes the menu.
class LanguageMenuButton extends StatefulWidget {
  const LanguageMenuButton({super.key, this.iconOnly = false});

  /// Only the globe, 48 x 48, where the title needs the space (S-2, S-5).
  /// The menu shows which language is on.
  final bool iconOnly;

  /// How many language menus are open now (one at most, on the top screen).
  static int _openMenus = 0;

  /// For a screen with its own PopScope: Back reaches every PopScope of the
  /// screen, and while the menu is open it belongs to the menu.
  static bool get isMenuOpen => _openMenus > 0;

  @override
  State<LanguageMenuButton> createState() => _LanguageMenuButtonState();
}

class _LanguageMenuButtonState extends State<LanguageMenuButton> {
  final _menu = MenuController();
  bool _isOpen = false;

  void _setOpen(bool isOpen) {
    if (isOpen == _isOpen) return;
    _isOpen = isOpen;
    LanguageMenuButton._openMenus += isOpen ? 1 : -1;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    // The screen can go away while its menu is open.
    if (_isOpen) LanguageMenuButton._openMenus--;
    _isOpen = false;
    super.dispose();
  }

  /// Each language name is written in its own language,
  /// so we read it from that language's .arb file.
  static String _nativeName(String code) =>
      lookupAppLocalizations(Locale(code)).languageNameNative;

  @override
  Widget build(BuildContext context) {
    final current = Localizations.localeOf(context).languageCode;
    // Same color as the icons around it (white in a gradient AppBar).
    final foreground = IconTheme.of(context).color;

    final colors = context.appColors;

    // An open menu is not a route, so Back would skip it and close the screen
    // or the app. PopScope gives Back to the menu while it is open.
    return PopScope(
      canPop: !_isOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _menu.close();
      },
      child: MenuAnchor(
        controller: _menu,
        onOpen: () => _setOpen(true),
        onClose: () => _setOpen(false),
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
              style: MenuItemButton.styleFrom(minimumSize: const Size(140, 48)),
              onPressed: () => setAppLanguage(code),
              // A fixed-width slot keeps all names aligned, with or without
              // the check mark.
              leadingIcon: SizedBox(
                width: 24,
                child: code == current ? const Icon(Icons.check) : null,
              ),
              child: Semantics(
                selected: code == current,
                child: Text(_nativeName(code)),
              ),
            ),
        ],
        builder: (context, controller, _) {
          void toggle() =>
              controller.isOpen ? controller.close() : controller.open();
          final tooltip = AppLocalizations.of(context).menuLanguage;
          if (widget.iconOnly) {
            return IconButton(
              tooltip: tooltip,
              color: foreground,
              icon: const Icon(Icons.language),
              onPressed: toggle,
            );
          }
          return Tooltip(
            message: tooltip,
            child: TextButton(
              style: TextButton.styleFrom(
                foregroundColor: foreground,
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              onPressed: toggle,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.language, size: 20),
                  const SizedBox(width: 6),
                  Text(_nativeName(current)),
                  const Icon(Icons.arrow_drop_down),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
