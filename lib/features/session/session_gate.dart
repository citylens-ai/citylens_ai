import 'package:material_ui/material_ui.dart';

import 'session_controller.dart';

/// Sits above the Navigator. While the session is being checked or is over,
/// it shows a loading screen INSTEAD of the app: [child] is not in the widget
/// tree at all, so no screen, dialog or map can show private data.
///
/// It also tells the controller when the app leaves the screen and returns.
class SessionGate extends StatefulWidget {
  const SessionGate({super.key, required this.child});

  final Widget child;

  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> with WidgetsBindingObserver {
  bool _away = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Leaving: inactive, hidden, paused. Returning: hidden, inactive, resumed.
  /// "inactive" alone (for example the notification shade) is not leaving.
  /// Flutter draws nothing while hidden, so checking on "inactive" is before
  /// the first frame that the user can see.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final session = context
        .getInheritedWidgetOfExactType<SessionScope>()!
        .notifier!;
    switch (state) {
      case AppLifecycleState.hidden:
        if (!_away) session.onLeave();
        _away = true;
      case AppLifecycleState.inactive || AppLifecycleState.resumed:
        if (_away) {
          _away = false;
          session.onReturn();
        }
      case AppLifecycleState.paused || AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) => SessionScope.of(context).isBlocked
      ? const Scaffold(body: Center(child: CircularProgressIndicator()))
      : widget.child;
}
