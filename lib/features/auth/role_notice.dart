import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../theme.dart';
import 'user_role.dart';

/// "You are in a crew account" (FR-70): a short message over [child], after a
/// sign-in to an account with another role than the one picked on S-0.
///
/// Not a SnackBar: that one takes the touches of the buttons under it and
/// delays the next SnackBar. Here touches go through to the screen.
class RoleNotice extends StatefulWidget {
  const RoleNotice({super.key, required this.role, required this.child});

  /// The role to tell about. The message hides itself and sets it to null.
  final ValueNotifier<UserRole?> role;
  final Widget child;

  static const Duration time = Duration(seconds: 5);

  @override
  State<RoleNotice> createState() => _RoleNoticeState();
}

class _RoleNoticeState extends State<RoleNotice> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    widget.role.addListener(_onRole);
  }

  @override
  void dispose() {
    widget.role.removeListener(_onRole);
    _timer?.cancel();
    super.dispose();
  }

  void _onRole() {
    _timer?.cancel();
    if (widget.role.value != null) {
      _timer = Timer(RoleNotice.time, () => widget.role.value = null);
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final role = widget.role.value;
    return Stack(
      children: [
        widget.child,
        if (role != null)
          Positioned.fill(
            child: IgnorePointer(
              child: SafeArea(
                minimum: const EdgeInsets.all(16),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: _Message(role),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.role);

  final UserRole role;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    // liveRegion: a screen reader reads it when it appears.
    return Semantics(
      liveRegion: true,
      child: Material(
        elevation: 4,
        color: colors.calmTint,
        shape: StadiumBorder(side: BorderSide(color: colors.calmAccent)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Text(
            AppLocalizations.of(context).signedInAs(role.name),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: colors.onCalmTint),
          ),
        ),
      ),
    );
  }
}
