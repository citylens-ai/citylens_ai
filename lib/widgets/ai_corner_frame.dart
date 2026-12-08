import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Draws amber "AI detection" corner brackets on top of [child]
/// (the same corners as in the app logo).
class AiCornerFrame extends StatelessWidget {
  const AiCornerFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        // IgnorePointer: the frame is decoration only, taps go through.
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _CornersPainter(color: context.appColors.amber),
            ),
          ),
        ),
      ],
    );
  }
}

/// CustomPainter = drawing with code on a Canvas (lines, shapes).
class _CornersPainter extends CustomPainter {
  const _CornersPainter({required this.color});

  final Color color;

  static const double _inset = 10;
  static const double _length = 28;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const l = _inset;
    final r = size.width - _inset;
    const t = _inset;
    final b = size.height - _inset;

    // Each corner is one "L": start on one edge, go to the corner, then along
    // the other edge.
    void corner(Offset a, Offset corner, Offset c) => canvas.drawPath(
      Path()
        ..moveTo(a.dx, a.dy)
        ..lineTo(corner.dx, corner.dy)
        ..lineTo(c.dx, c.dy),
      paint,
    );

    corner(
      const Offset(l, t + _length),
      const Offset(l, t),
      const Offset(l + _length, t),
    );
    corner(Offset(r - _length, t), Offset(r, t), Offset(r, t + _length));
    corner(Offset(r, b - _length), Offset(r, b), Offset(r - _length, b));
    corner(Offset(l + _length, b), Offset(l, b), Offset(l, b - _length));
  }

  @override
  bool shouldRepaint(_CornersPainter oldDelegate) => oldDelegate.color != color;
}
