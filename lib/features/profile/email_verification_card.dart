import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/notice_box.dart';
import '../auth/auth_fields.dart';
import '../auth/auth_repository.dart';
import 'profile_card.dart';

/// Email verification (FR-72). Nothing else in the app asks for it. It keeps
/// the password safe: Google replaces the password of an account whose email
/// was never verified (SF-18).
class EmailVerificationCard extends StatefulWidget {
  const EmailVerificationCard({super.key});

  @override
  State<EmailVerificationCard> createState() => _EmailVerificationCardState();
}

class _EmailVerificationCardState extends State<EmailVerificationCard>
    with WidgetsBindingObserver {
  bool _sending = false;
  AuthFailure? _failure;

  /// Runs only while the button waits, to count the seconds.
  Timer? _seconds;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    _count();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _seconds?.cancel();
    super.dispose();
  }

  /// The link opens in the browser, so the user comes back from there.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  void _refresh() {
    final auth = AuthScope.read(context);
    if (!(auth.user?.emailVerified ?? true)) unawaited(auth.refreshAccount());
  }

  void _count() {
    _seconds?.cancel();
    if (AuthScope.read(context).verificationWait <= Duration.zero) return;
    _seconds = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (AuthScope.read(context).verificationWait <= Duration.zero) {
        timer.cancel();
      }
      setState(() {});
    });
  }

  Future<void> _send() async {
    if (_sending) return;
    setState(() {
      _sending = true;
      _failure = null;
    });
    try {
      await AuthScope.read(context).sendEmailVerification(
        language: Localizations.localeOf(context).languageCode,
      );
    } on AuthException catch (e) {
      if (mounted) setState(() => _failure = e.failure);
    } finally {
      if (mounted) {
        setState(() => _sending = false);
        _count();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = AuthScope.of(context);
    // Null for a moment during logout.
    final verified = auth.user?.emailVerified ?? true;
    // Rounded up, so it never says 0 while the button still waits.
    final wait = (auth.verificationWait.inMilliseconds / 1000).ceil();

    return ProfileCard(
      title: l10n.verifyEmailTitle,
      children: verified
          ? [
              NoticeBox(
                text: l10n.emailVerified,
                icon: Icons.check_circle_outline,
              ),
            ]
          : [
              Text(l10n.verifyEmailBody),
              const SizedBox(height: 16),
              if (auth.verificationSent) ...[
                Semantics(
                  liveRegion: true,
                  child: NoticeBox(text: l10n.verifyEmailSent),
                ),
                const SizedBox(height: 12),
              ],
              if (_failure != null) ...[
                AuthFailureNotice(_failure!),
                const SizedBox(height: 12),
              ],
              SecondaryButton(
                label: wait > 0
                    ? l10n.verifyEmailWait(wait)
                    : l10n.verifyEmailButton,
                isLoading: _sending,
                onPressed: wait > 0 ? null : _send,
              ),
            ],
    );
  }
}
