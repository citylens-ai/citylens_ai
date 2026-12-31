import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../auth/auth_validators.dart';
import 'staff_code.dart';

/// The first field of S-1 for the crew and the managers: a worker's code or an
/// email (SF-20). An email always has "@", and a code never has it.
class StaffLoginField extends StatelessWidget {
  const StaffLoginField({
    super.key,
    required this.controller,
    this.textInputAction = TextInputAction.next,
  });

  final TextEditingController controller;
  final TextInputAction textInputAction;

  /// Says only what was typed wrong, never whether a code exists.
  static String? validate(AppLocalizations l10n, String input) {
    if (input.trim().isEmpty) return l10n.staffLoginRequired;
    if (input.contains('@')) return validateEmail(input)?.message(l10n);
    return normalizeStaffCode(input) == null ? l10n.staffLoginInvalid : null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      autofillHints: const [AutofillHints.username, AutofillHints.email],
      autocorrect: false,
      enableSuggestions: false,
      scrollPadding: const EdgeInsets.fromLTRB(20, 56, 20, 88),
      textInputAction: textInputAction,
      textDirection: TextDirection.ltr,
      decoration: const InputDecoration(
        hintText: 'ABCD-2345',
        prefixIcon: Icon(Icons.badge_outlined),
        errorMaxLines: 3,
      ),
      validator: (value) => validate(l10n, value ?? ''),
    );
  }
}
