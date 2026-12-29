import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../auth/auth_repository.dart';
import 'google_accounts.dart';

/// Google accounts for emulator mode only (docs/dev/firebase-emulator.md).
/// The Auth emulator accepts made-up tokens, so nothing reaches Google. The
/// dialog is for developers, so its texts are not translated.
class EmulatorGoogleAccounts implements GoogleAccounts {
  static const List<String> emails = [
    'new.google@example.com',
    'resident@example.com',
    'crew@example.com',
  ];

  @override
  Future<PickedGoogleAccount> pick() async {
    final picked = await showDialog<String>(
      context: _navigator().context,
      builder: (context) => SimpleDialog(
        title: const Text('EMULATOR - fake Google'),
        children: [
          for (final choice in [...emails, _noServices])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, choice),
              child: Text(choice),
            ),
        ],
      ),
    );
    if (picked == null) throw const AuthException(AuthFailure.googleCancelled);
    if (picked == _noServices) {
      throw const AuthException(AuthFailure.googleUnavailable);
    }
    return (id: 'google-$picked', idToken: fakeGoogleToken(picked));
  }

  static const _noServices = 'No Google Play services';

  @override
  Future<void> signOut() async => debugPrint('Fake Google: signed out');

  /// The Navigator of the app. This class is created before the app, so it
  /// has no BuildContext of its own.
  static NavigatorState _navigator() {
    NavigatorState? found;
    void search(Element element) {
      if (found != null) return;
      if (element is StatefulElement && element.state is NavigatorState) {
        found = element.state as NavigatorState;
        return;
      }
      element.visitChildren(search);
    }

    WidgetsBinding.instance.rootElement!.visitChildren(search);
    return found!;
  }
}

/// An unsigned token. Only the Auth emulator accepts it.
String fakeGoogleToken(String email) => jsonEncode({
  'sub': 'google-$email',
  'email': email,
  'email_verified': true,
});
