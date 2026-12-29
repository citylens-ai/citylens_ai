import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'app_logo.dart';
import 'round_surface.dart';

/// The plain header of the crew screens (S-2, S-5), the resident screens
/// (S-6, S-7) and the ops room (S-8): round buttons and the title on the
/// background of the screen, no bar.
///
/// The title is never cut. When it does not fit between the buttons (a small
/// phone, large text) the logo is left out, and if that is not enough the
/// title moves to its own line under the buttons.
class PlainHeader extends StatelessWidget {
  const PlainHeader({
    super.key,
    required this.title,
    required this.leading,
    required this.actions,
  });

  final String title;

  /// One icon button, 48 px wide: the side menu or "back".
  final Widget leading;

  /// Icon buttons, 48 px wide each.
  final List<Widget> actions;

  static const double _button = 48;
  static const double _gap = 8;
  static const double _logo = 32;

  /// The width of the title on one line, at the text size of the phone.
  double _titleWidth(BuildContext context, TextStyle? style) {
    final painter = TextPainter(
      text: TextSpan(text: title, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final width = painter.width.ceilToDouble();
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = DefaultTextStyle.of(context).style
        .merge(theme.textTheme.titleLarge);
    // Read aloud as the name of the screen, like the title of an AppBar.
    final titleText = Semantics(
      header: true,
      namesRoute: true,
      child: Text(title, style: style),
    );

    // There is no AppBar here to choose the color of the status-bar icons,
    // so AnnotatedRegion does it: dark icons in light mode, and vice versa.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: IconTheme.merge(
            data: IconThemeData(color: context.appColors.primaryInk),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final free =
                    constraints.maxWidth -
                    (_button + _gap) * (1 + actions.length);
                final width = _titleWidth(context, style);
                final fits = width <= free;
                final showLogo = width + _logo + _gap <= free;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        RoundSurface(child: leading),
                        const SizedBox(width: _gap),
                        if (showLogo) ...[
                          const AppLogo(size: _logo),
                          const SizedBox(width: _gap),
                        ],
                        Expanded(child: fits ? titleText : const SizedBox()),
                        for (final action in actions) ...[
                          const SizedBox(width: _gap),
                          RoundSurface(child: action),
                        ],
                      ],
                    ),
                    if (!fits)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: titleText,
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
