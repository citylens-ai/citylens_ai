import 'package:material_ui/material_ui.dart';

/// Shows a short message at the bottom of the screen.
/// Used by prototype buttons whose real action needs a backend.
void showDemoSnackBar(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
