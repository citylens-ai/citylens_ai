import 'package:material_ui/material_ui.dart';

/// Shows a short message at the bottom of the screen.
/// Used by prototype buttons whose real action needs a backend.
///
/// With an [action] (for example "Undo") the SnackBar stays 5 seconds.
/// `persist: false` is needed: by default a SnackBar with an action stays
/// open until the user closes it.
void showDemoSnackBar(
  BuildContext context,
  String message, {
  SnackBarAction? action,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: action,
        persist: action == null ? null : false,
        duration: action == null
            ? const Duration(seconds: 4)
            : const Duration(seconds: 5),
      ),
    );
}
