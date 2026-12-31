import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../auth/auth_controller.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../widgets/app_buttons.dart';
import '../auth/auth_fields.dart';
import '../auth/auth_repository.dart';
import '../staff/staff_code.dart';
import 'profile_card.dart';
import 'profile_name.dart';

/// The details of the account (FR-56) and the name, which can be changed
/// (FR-57).
class AccountCard extends StatefulWidget {
  const AccountCard({super.key});

  /// How long to wait for the server before the button is free again.
  static const Duration answerTimeout = Duration(seconds: 10);

  @override
  State<AccountCard> createState() => _AccountCardState();
}

class _AccountCardState extends State<AccountCard> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();

  /// The account's name when it was last copied into the field.
  String? _shownName;
  bool _saving = false;
  AuthFailure? _failure;

  /// Counts the saves, so that a late answer to an old one is ignored.
  int _lastSave = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The name can also arrive or change later (another device). Then the
    // field follows it, unless the user is in the middle of an edit.
    final name = AuthScope.of(context).user?.name ?? '';
    if (name == _shownName) return;
    if (_shownName == null || _name.text == _shownName) _name.text = name;
    _shownName = name;
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _failure = null);
    if (!_formKey.currentState!.validate()) return;

    final l10n = AppLocalizations.of(context);
    final name = normalizeName(_name.text);
    _name.text = name;
    FocusScope.of(context).unfocus();
    final save = ++_lastSave;
    setState(() => _saving = true);

    final answer = AuthScope.read(context).saveName(name);
    try {
      await answer.timeout(AccountCard.answerTimeout);
      if (mounted) {
        _showMessage(name.isEmpty ? l10n.nameRemoved : l10n.nameSaved);
      }
    } on TimeoutException {
      // Offline: Firestore keeps the change on the phone and sends it when
      // the connection is back. A refusal can still come later.
      unawaited(
        answer.then(
          (_) {},
          onError: (Object e) {
            if (save == _lastSave) _onFailed(e);
          },
        ),
      );
      if (mounted) _showMessage(l10n.namePending);
    } catch (e) {
      _onFailed(e);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Does nothing when the screen was closed in the meantime.
  void _onFailed(Object error) {
    if (!mounted) return;
    setState(
      () => _failure = error is AuthException
          ? error.failure
          : AuthFailure.unknown,
    );
  }

  void _showMessage(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Null for a moment during logout, before the screen is removed.
    final user = AuthScope.of(context).user;

    return ProfileCard(
      title: l10n.profileDetailsTitle,
      children: [
        FieldTitle(l10n.emailLabel),
        // Email addresses are always written left-to-right. A worker without
        // one has a hidden address, which is never shown (SF-20).
        if (user?.hasEmail ?? true)
          _ReadOnlyValue(user?.email ?? '', textDirection: TextDirection.ltr)
        else
          _ReadOnlyValue(l10n.noEmailYet),
        if (user?.staffCode case final code?) ...[
          const SizedBox(height: 16),
          FieldTitle(l10n.staffCodeLabel),
          _ReadOnlyValue(
            formatStaffCode(code),
            textDirection: TextDirection.ltr,
          ),
        ],
        const SizedBox(height: 16),
        FieldTitle(l10n.roleLabel),
        _ReadOnlyValue(user?.role.label(l10n) ?? ''),
        const SizedBox(height: 16),
        FieldTitle(l10n.nameLabel),
        Form(
          key: _formKey,
          child: TextFormField(
            controller: _name,
            keyboardType: TextInputType.name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.name],
            // Room for the title above and the error below, over the keyboard.
            scrollPadding: const EdgeInsets.fromLTRB(20, 56, 20, 88),
            onFieldSubmitted: (_) => _save(),
            decoration: InputDecoration(
              // The manager sees the name of a worker (SF-21).
              helperText: user?.staffCode == null
                  ? l10n.nameHelper(maxNameLength)
                  : l10n.nameHelperStaff(maxNameLength),
              helperMaxLines: 3,
              errorMaxLines: 3,
              prefixIcon: const Icon(Icons.person_outline),
            ),
            validator: (value) => isNameTooLong(value ?? '')
                ? l10n.nameTooLong(maxNameLength)
                : null,
          ),
        ),
        const SizedBox(height: 16),
        if (_failure != null) ...[
          AuthErrorBanner(_failure!.message(l10n)),
          const SizedBox(height: 12),
        ],
        PrimaryButton(
          label: l10n.saveName,
          isLoading: _saving,
          // Right after sign-up there is no document to save the name in yet.
          onPressed: user?.profileExists ?? false ? _save : null,
        ),
      ],
    );
  }
}

/// A value that the user can read but not change. It is plain text and not a
/// disabled field, so it is clear that it cannot be edited.
class _ReadOnlyValue extends StatelessWidget {
  const _ReadOnlyValue(this.value, {this.textDirection});

  final String value;
  final TextDirection? textDirection;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Text(
      value,
      textDirection: textDirection,
      // The start side of the screen, not of the text: an email is
      // left-to-right, but in Hebrew and Arabic its lines start on the right.
      textAlign: Directionality.of(context) == TextDirection.rtl
          ? TextAlign.right
          : TextAlign.left,
      style: Theme.of(context).textTheme.bodyLarge,
    ),
  );
}
