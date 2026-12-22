import 'package:flutter/widgets.dart';

/// Shown instead of the app when it was built with settings it must not run
/// with. Developers only, so the text is not translated.
class StartupErrorScreen extends StatelessWidget {
  const StartupErrorScreen({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: const Color(0xFFFFFFFF),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Text(
              message,
              style: const TextStyle(fontSize: 18, color: Color(0xFFB00020)),
            ),
          ),
        ),
      ),
    ),
  );
}
