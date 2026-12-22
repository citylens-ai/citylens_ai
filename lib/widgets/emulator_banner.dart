import 'package:flutter/widgets.dart';

/// A corner ribbon over the whole app in emulator mode, so nobody mistakes
/// test data for real data. Developers only, so the text is not translated.
class EmulatorBanner extends StatelessWidget {
  const EmulatorBanner({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Banner(
    message: 'EMULATOR',
    location: BannerLocation.bottomStart,
    // Above MaterialApp there is no Directionality yet.
    textDirection: TextDirection.ltr,
    layoutDirection: TextDirection.ltr,
    child: child,
  );
}
