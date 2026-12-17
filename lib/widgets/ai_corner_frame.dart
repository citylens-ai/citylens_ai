import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Draws soft warm terracotta (#D67D53) AI corner accents on top of [child].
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
              painter: _CornersPainter(color: context.appColors.urgentAccent),
            ),
          ),
        ),
      ],
    );
  }
}

class _CornersPainter extends CustomPainter {
  const _CornersPainter({required this.color});

  final Color color;

  static const double _inset = 10;
  static const double _length = 26;
  static const double _radius = 12;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const l = _inset;
    final r = size.width - _inset;
    const t = _inset;
    final b = size.height - _inset;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(l, t + _length)
        ..lineTo(l, t + _radius)
        ..quadraticBezierTo(l, t, l + _radius, t)
        ..lineTo(l + _length, t),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(r - _length, t)
        ..lineTo(r - _radius, t)
        ..quadraticBezierTo(r, t, r, t + _radius)
        ..lineTo(r, t + _length),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(r, b - _length)
        ..lineTo(r, b - _radius)
        ..quadraticBezierTo(r, b, r - _radius, b)
        ..lineTo(r - _length, b),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(l + _length, b)
        ..lineTo(l + _radius, b)
        ..quadraticBezierTo(l, b, l, b - _radius)
        ..lineTo(l, b - _length),
      paint,
    );
  }

  @override
  bool shouldRepaint(_CornersPainter oldDelegate) => oldDelegate.color != color;
}
