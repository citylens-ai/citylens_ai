import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// The number of a stop in the color of its severity, the same on the map and
/// in the list (S-2), so the eye can match them. Urgent stops have a second,
/// terracotta ring, like the urgent markers of S-8.
class StopBadge extends StatelessWidget {
  const StopBadge({
    super.key,
    required this.number,
    required this.severity,
    required this.isUrgent,
    this.onMap = false,
  });

  final int number;
  final int severity;
  final bool isUrgent;

  /// On the map a white ring and a shadow lift the circle off the streets.
  final bool onMap;

  /// Room for two digits at 130% text.
  static const double size = 44;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final Widget circle = Container(
      width: isUrgent ? size : 38,
      height: isUrgent ? size : 38,
      padding: EdgeInsets.all(isUrgent ? 3 : 0),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isUrgent ? colors.urgentAccent : null,
        boxShadow: onMap
            ? const [BoxShadow(blurRadius: 3, color: mapMarkerShadow)]
            : null,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: colors.severityColor(severity),
          border: Border.all(
            color: onMap ? mapMarkerRing : colors.surfaceCard,
            width: 2,
          ),
        ),
        child: Center(
          child: Text(
            '$number',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: colors.onSeverityColor(severity),
            ),
          ),
        ),
      ),
    );
    return SizedBox.square(
      dimension: size,
      child: Center(child: circle),
    );
  }
}
