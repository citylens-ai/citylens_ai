import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'message_card.dart';

/// Shown instead of the app when it was built with settings it must not run
/// with. Developers only, so the text is not translated.
class StartupErrorScreen extends StatelessWidget {
  const StartupErrorScreen({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: buildLightTheme(),
    darkTheme: buildDarkTheme(),
    home: Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            // No logo here: its spoken name needs the translations.
            child: MessageCard(icon: Icons.error_outline, title: message),
          ),
        ),
      ),
    ),
  );
}
