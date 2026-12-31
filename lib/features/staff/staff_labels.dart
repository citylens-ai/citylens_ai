import '../../l10n/app_localizations.dart';
import 'staff_repository.dart';

extension StaffFailureMessage on StaffFailure {
  String message(AppLocalizations l10n) => switch (this) {
    StaffFailure.network => l10n.staffErrorNetwork,
    StaffFailure.emailInUse => l10n.staffErrorEmailInUse,
    StaffFailure.emailRefused => l10n.emailInvalid,
    StaffFailure.notCreated => l10n.staffErrorNotCreated,
    StaffFailure.unfinished => l10n.staffErrorUnfinished,
    StaffFailure.notAllowed => l10n.staffErrorNotAllowed,
    StaffFailure.unknown => l10n.authErrorUnknown,
  };
}
