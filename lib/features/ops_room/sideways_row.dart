import 'package:material_ui/material_ui.dart';

import '../../theme.dart';

/// Children in one row that scrolls sideways. At a side that has more to
/// show, the row fades out and an arrow points there. The start is on the
/// right in Hebrew and Arabic: the scroll view follows the text direction.
class SidewaysRow extends StatefulWidget {
  const SidewaysRow({super.key, required this.children});

  final List<Widget> children;

  @override
  State<SidewaysRow> createState() => _SidewaysRowState();
}

class _SidewaysRowState extends State<SidewaysRow> {
  bool _moreBefore = false;
  bool _moreAfter = false;

  void _update(ScrollMetrics metrics) {
    final before = metrics.extentBefore > 1;
    final after = metrics.extentAfter > 1;
    if (before == _moreBefore && after == _moreAfter) return;
    setState(() {
      _moreBefore = before;
      _moreAfter = after;
    });
  }

  @override
  Widget build(BuildContext context) =>
      // Sent when the row or its content changes size, also the first time.
      NotificationListener<ScrollMetricsNotification>(
        onNotification: (notification) {
          _update(notification.metrics);
          return false;
        },
        child: NotificationListener<ScrollUpdateNotification>(
          onNotification: (notification) {
            _update(notification.metrics);
            return false;
          },
          child: Stack(
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(spacing: 8, children: widget.children),
              ),
              if (_moreBefore) const _MoreMark(atEnd: false),
              if (_moreAfter) const _MoreMark(atEnd: true),
            ],
          ),
        ),
      );
}

/// The fade and the arrow at one side. Decoration only: a tap goes through
/// to the chip under it, and a screen reader does not need it.
class _MoreMark extends StatelessWidget {
  const _MoreMark({required this.atEnd});

  final bool atEnd;

  @override
  Widget build(BuildContext context) {
    final background = Theme.of(context).scaffoldBackgroundColor;
    final clear = background.withValues(alpha: 0);
    return PositionedDirectional(
      top: 0,
      bottom: 0,
      start: atEnd ? null : 0,
      end: atEnd ? 0 : null,
      width: 48,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: atEnd
                    ? [clear, background, background]
                    : [background, background, clear],
              ),
            ),
            child: Align(
              alignment: atEnd
                  ? AlignmentDirectional.centerEnd
                  : AlignmentDirectional.centerStart,
              // These icons turn around by themselves in Hebrew and Arabic.
              child: Icon(
                atEnd ? Icons.chevron_right : Icons.chevron_left,
                color: context.appColors.primaryInk,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
