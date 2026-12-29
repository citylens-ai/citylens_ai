import 'package:material_ui/material_ui.dart';

import '../../theme.dart';
import '../../widgets/app_buttons.dart';

/// "Continue with Google" and "Connect Google": a secondary button with the
/// Google logo.
class GoogleButton extends StatelessWidget {
  const GoogleButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) => SecondaryButton(
    label: label,
    onPressed: onPressed,
    isLoading: isLoading,
    leading: const GoogleLogo(),
  );
}

/// The Google "G", drawn from the official 18 x 18 shape in its four colors,
/// so no image file is needed. The label next to it says "Google", so screen
/// readers skip it.
class GoogleLogo extends StatelessWidget {
  const GoogleLogo({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(size: Size.square(20), painter: _GoogleLogoPainter());
}

class _GoogleLogoPainter extends CustomPainter {
  const _GoogleLogoPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 18);
    void part(Color color, void Function(Path path) draw) {
      final path = Path();
      draw(path);
      canvas.drawPath(path..close(), Paint()..color = color);
    }

    const big = Radius.circular(8.997);
    const small = Radius.circular(5.41);
    part(
      googleBlue,
      (p) => p
        ..moveTo(17.64, 9.2)
        ..relativeCubicTo(0, -.637, -.057, -1.251, -.164, -1.84)
        ..lineTo(9, 7.36)
        ..relativeLineTo(0, 3.481)
        ..relativeLineTo(4.844, 0)
        ..relativeCubicTo(-.209, 1.125, -.843, 2.078, -1.796, 2.717)
        ..relativeLineTo(0, 2.258)
        ..relativeLineTo(2.908, 0)
        ..relativeCubicTo(1.702, -1.567, 2.684, -3.874, 2.684, -6.615),
    );
    part(
      googleGreen,
      (p) => p
        ..moveTo(9, 18)
        ..relativeCubicTo(2.43, 0, 4.467, -.806, 5.956, -2.18)
        ..relativeLineTo(-2.908, -2.259)
        ..relativeCubicTo(-.806, .54, -1.837, .86, -3.048, .86)
        ..relativeCubicTo(-2.344, 0, -4.328, -1.584, -5.036, -3.711)
        ..lineTo(.957, 10.71)
        ..relativeLineTo(0, 2.332)
        ..arcToPoint(const Offset(9, 18), radius: big, clockwise: false),
    );
    part(
      googleYellow,
      (p) => p
        ..moveTo(3.964, 10.71)
        ..arcToPoint(const Offset(3.682, 9), radius: small)
        ..relativeCubicTo(0, -.593, .102, -1.17, .282, -1.71)
        ..lineTo(3.964, 4.958)
        ..lineTo(.957, 4.958)
        ..arcToPoint(const Offset(0, 9), radius: big, clockwise: false)
        ..relativeCubicTo(0, 1.452, .348, 2.827, .957, 4.042),
    );
    part(
      googleRed,
      (p) => p
        ..moveTo(9, 3.58)
        ..relativeCubicTo(1.321, 0, 2.508, .454, 3.44, 1.345)
        ..relativeLineTo(2.582, -2.58)
        ..cubicTo(13.463, .891, 11.426, 0, 9, 0)
        ..arcToPoint(const Offset(.957, 4.958), radius: big, clockwise: false)
        ..lineTo(3.964, 7.29)
        ..cubicTo(4.672, 5.163, 6.656, 3.58, 9, 3.58),
    );
  }

  @override
  bool shouldRepaint(_GoogleLogoPainter oldDelegate) => false;
}
