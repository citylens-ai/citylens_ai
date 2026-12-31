import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/notice_box.dart';
import '../auth/auth_fields.dart';
import '../auth/auth_layout.dart';
import '../auth/auth_repository.dart';
import '../auth/auth_validators.dart';
import 'profile_card.dart';

/// A worker with a code adds or changes the email (SF-20). The address counts
/// only after its link was opened.
class ChangeEmailCard extends StatefulWidget {
  const ChangeEmailCard({super.key});

  @override
  State<ChangeEmailCard> createState() => _ChangeEmailCardState();
}

class _ChangeEmailCardState extends State<ChangeEmailCard>
    with WidgetsBindingObserver {
  /// Replaced after a success: a new key makes new, empty fields.
  var _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  bool _busy = false;
  AuthFailure? _failure;
  String? _waiting;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadWaiting();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  /// The link opens in the browser. After it the app has to sign in again.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waiting != null) {
      AuthScope.read(context).refreshAccount();
    }
  }

  Future<void> _loadWaiting() async {
    try {
      final waiting = await AuthScope.read(context).waitingEmail();
      if (mounted) setState(() => _waiting = waiting);
    } on AuthException {
      // Only a reminder: without a connection it is not shown.
    }
  }

  Future<void> _send() async {
    if (_busy) return;
    setState(() => _failure = null);
    if (!validateAndShowErrors(_formKey)) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    final email = normalizeEmail(_email.text);
    try {
      await AuthScope.read(context).changeEmail(
        currentPassword: _password.text,
        newEmail: email,
        language: Localizations.localeOf(context).languageCode,
      );
      if (!mounted) return;
      setState(() {
        _waiting = email;
        _email.clear();
        _password.clear();
        _formKey = GlobalKey<FormState>();
      });
    } on AuthException catch (e) {
      if (mounted) setState(() => _failure = e.failure);
    } catch (_) {
      // Not logged: nothing about a password may reach the log (NFR-23).
      if (mounted) setState(() => _failure = AuthFailure.unknown);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Null for a moment during logout.
    final user = AuthScope.of(context).user;
    return ProfileCard(
      title: user?.hasEmail ?? true
          ? l10n.changeEmailTitle
          : l10n.addEmailTitle,
      children: [
        if (_waiting case final waiting? when waiting != user?.email) ...[
          Semantics(
            liveRegion: true,
            child: NoticeBox(
              text: l10n.changeEmailWaiting(bidiIsolate(waiting)),
              icon: Icons.mark_email_unread_outlined,
            ),
          ),
          const SizedBox(height: 16),
        ],
        Text(l10n.changeEmailText),
        const SizedBox(height: 16),
        Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FieldTitle(l10n.newEmailLabel),
              EmailField(controller: _email, notThis: user?.email),
              const SizedBox(height: 16),
              FieldTitle(l10n.currentPasswordLabel),
              PasswordField(
                controller: _password,
                onSubmitted: _send,
                validator: (value) => validatePassword(
                  value ?? '',
                  checkLength: false,
                )?.message(l10n),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_failure case final failure?) ...[
          AuthErrorBanner(failure.message(l10n)),
          const SizedBox(height: 12),
        ],
        PrimaryButton(
          label: l10n.changeEmailButton,
          isLoading: _busy,
          onPressed: _send,
        ),
      ],
    );
  }
}
