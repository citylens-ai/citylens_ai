import 'package:material_ui/material_ui.dart';

/// The main action of a screen: a filled button, at most one per screen.
/// While [isLoading] it is disabled and shows a spinner instead of the text.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const FilledButton(
        onPressed: null,
        // The default (primary) color: it stays visible on a disabled button.
        child: SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
    }
    final text = Text(label, textAlign: TextAlign.center);
    return icon == null
        ? FilledButton(onPressed: onPressed, child: text)
        : FilledButton.icon(
            onPressed: onPressed,
            icon: Icon(icon),
            label: text,
          );
  }
}

/// A second action next to the main one: a soft border on the card color.
/// While [isLoading] it is disabled and shows a spinner instead of the icon.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.leading,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Instead of [icon], for a logo that is not an icon.
  final Widget? leading;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    // Size, border and shape come from the theme.
    final style = OutlinedButton.styleFrom(
      backgroundColor: Theme.of(context).colorScheme.surface,
    );
    final text = Text(label, textAlign: TextAlign.center);
    if (isLoading) {
      return OutlinedButton.icon(
        style: style,
        onPressed: null,
        icon: const SizedBox.square(
          dimension: 20,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
        label: text,
      );
    }
    final leading = this.leading ?? (icon == null ? null : Icon(icon));
    return leading == null
        ? OutlinedButton(style: style, onPressed: onPressed, child: text)
        : OutlinedButton.icon(
            style: style,
            onPressed: onPressed,
            icon: leading,
            label: text,
          );
  }
}
