import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../data/app_services.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../widgets/app_buttons.dart';
import '../../widgets/notice_box.dart';
import '../../widgets/plain_header.dart';
import '../auth/auth_fields.dart';
import '../auth/auth_layout.dart';
import '../auth/auth_repository.dart';
import '../auth/auth_validators.dart';
import '../google_sign_in/google_button.dart';
import '../profile/profile_card.dart';

/// S-15: a resident deletes the account (SF-25, FR-61). It says what is deleted
/// and what stays, checks the password (or Google), and asks one last time.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _password = TextEditingController();
  bool _busy = false;
  AuthFailure? _failure;

  /// Reports that are only on this phone.
  int _unsent = 0;
  bool _counted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_counted) return;
    _counted = true;
    _countUnsent();
  }

  Future<void> _countUnsent() async {
    final uid = AuthScope.read(context).user?.uid;
    if (uid == null) return;
    try {
      final reports = await AppServices.of(context).reports
          .watchMyReports(uid)
          .first;
      if (!mounted) return;
      setState(() => _unsent = reports.where((r) => r.waitingToSend).length);
    } catch (e) {
      // The screen says anyway that unsent reports are deleted.
      debugPrint('The unsent reports were not counted: $e');
    }
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<bool> _confirm() async =>
      await showDialog<bool>(
        context: context,
        builder: (dialogContext) {
          final l10n = AppLocalizations.of(dialogContext);
          return AlertDialog(
            scrollable: true,
            title: Text(l10n.deleteAccountConfirmTitle),
            content: Text(l10n.deleteAccountConfirmBody),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: Text(l10n.cancel),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Theme.of(dialogContext).colorScheme.error,
                ),
                onPressed: () => Navigator.pop(dialogContext, true),
                child: Text(l10n.deleteAccountConfirm),
              ),
            ],
          );
        },
      ) ??
      false;

  Future<void> _submit({required bool withPassword}) async {
    if (_busy) return;
    setState(() => _failure = null);
    if (withPassword && !validateAndShowErrors(_formKey)) return;

    final auth = AuthScope.read(context);
    final cleanup = AppServices.of(context).phoneCleanup;
    final messenger = ScaffoldMessenger.of(context);
    final done = AppLocalizations.of(context).accountDeleted;
    final uid = auth.user?.uid;
    if (uid == null) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final identity = await auth.repository.confirmIdentity(
        currentPassword: withPassword ? _password.text : null,
      );
      if (identity == IdentityCheck.confirmed) {
        if (!mounted) return;
        // Nothing runs while the question waits.
        setState(() => _busy = false);
        if (!await _confirm() || !mounted) return;
        setState(() => _busy = true);
        await cleanup?.begin(uid);
        await auth.repository.deleteAccount();
      }
      // This screen is already closed: the deletion also signs out.
      await cleanup?.finish(uid);
      messenger.showSnackBar(SnackBar(content: Text(done)));
    } on AuthException catch (e) {
      // The resident agreed to lose the data on this phone, and the account is
      // already empty.
      if (e.failure == AuthFailure.deletionUnfinished) {
        await cleanup?.deleteFiles(uid);
      }
      await cleanup?.cancel();
      if (mounted) setState(() => _failure = e.failure);
    } catch (_) {
      // Not logged: nothing about a password may reach the log (NFR-23).
      await cleanup?.cancel();
      if (mounted) setState(() => _failure = AuthFailure.unknown);
    } finally {
      _password.clear();
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = AuthScope.of(context).user;
    final withPassword = user?.hasPassword ?? true;
    return PopScope(
      canPop: !_busy,
      child: Scaffold(
        body: Column(
          children: [
            PlainHeader(
              title: l10n.deleteAccountTitle,
              leading: const BackButton(),
              actions: const [],
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Center(
                    child: SizedBox(
                      width: 440,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Points(
                            title: l10n.deletedTitle,
                            icon: Icons.delete_outline,
                            points: [
                              l10n.deletedAccount,
                              l10n.deletedTexts,
                              l10n.deletedPhone,
                            ],
                          ),
                          const SizedBox(height: 12),
                          _Points(
                            title: l10n.keptTitle,
                            icon: Icons.location_city,
                            points: [
                              l10n.keptIssues,
                              l10n.keptCount,
                              l10n.keptWhy,
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (_unsent > 0) ...[
                            NoticeBox(
                              text: l10n.deleteUnsentWarning(_unsent),
                              icon: Icons.warning_amber,
                              needsAttention: true,
                            ),
                            const SizedBox(height: 12),
                          ],
                          ProfileCard(
                            title: l10n.confirmIdentityTitle,
                            children: [
                              if (withPassword)
                                Form(
                                  key: _formKey,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      FieldTitle(l10n.currentPasswordLabel),
                                      PasswordField(
                                        controller: _password,
                                        onSubmitted: () =>
                                            _submit(withPassword: true),
                                        validator: (value) => validatePassword(
                                          value ?? '',
                                          checkLength: false,
                                        )?.message(l10n),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                Text(l10n.confirmWithGoogle),
                              const SizedBox(height: 16),
                              if (_failure case final failure?) ...[
                                AuthFailureNotice(failure),
                                const SizedBox(height: 12),
                              ],
                              if (withPassword)
                                PrimaryButton(
                                  label: l10n.deleteAccountButton,
                                  isLoading: _busy,
                                  onPressed: () => _submit(withPassword: true),
                                )
                              else
                                GoogleButton(
                                  label: l10n.deleteAccountButton,
                                  isLoading: _busy,
                                  onPressed: () => _submit(withPassword: false),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Points extends StatelessWidget {
  const _Points({
    required this.title,
    required this.icon,
    required this.points,
  });

  final String title;
  final IconData icon;
  final List<String> points;

  @override
  Widget build(BuildContext context) => ProfileCard(
    title: title,
    children: [
      for (final point in points)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: Icon(icon, size: 24)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  point,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ],
          ),
        ),
    ],
  );
}
