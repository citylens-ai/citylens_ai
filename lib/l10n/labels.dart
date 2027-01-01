import '../features/auth/auth_repository.dart';
import '../features/auth/auth_validators.dart';
import '../models/issue.dart';
import '../features/auth/user_role.dart';
import 'app_localizations.dart';

// Translated labels for enums. Enums stay language-free in the models;
// the text comes from the .arb files.

extension IssueTypeLabel on IssueType {
  String label(AppLocalizations l10n) => switch (this) {
    IssueType.pothole => l10n.typePothole,
    IssueType.brokenLight => l10n.typeBrokenLight,
    IssueType.waste => l10n.typeWaste,
    IssueType.brokenSidewalk => l10n.typeBrokenSidewalk,
    IssueType.other => l10n.typeOther,
  };
}

extension IssueStatusLabel on IssueStatus {
  String label(AppLocalizations l10n) => switch (this) {
    IssueStatus.received => l10n.statusReceived,
    IssueStatus.planned => l10n.statusPlanned,
    IssueStatus.fixed => l10n.statusFixed,
  };
}

extension IssueStatusText on Issue {
  /// The status in words. Closed without a repair (SF-8) is not "fixed".
  String statusLabel(AppLocalizations l10n) =>
      noRepair ? l10n.statusNoRepair : status.label(l10n);
}

extension UserRoleLabel on UserRole {
  String label(AppLocalizations l10n) => switch (this) {
    UserRole.resident => l10n.roleResident,
    UserRole.crew => l10n.roleCrew,
    UserRole.manager => l10n.roleManager,
  };
}

extension AuthFailureMessage on AuthFailure {
  String message(AppLocalizations l10n) => switch (this) {
    AuthFailure.invalidCredentials => l10n.authErrorInvalidCredentials,
    AuthFailure.wrongCurrentPassword => l10n.authErrorWrongCurrentPassword,
    AuthFailure.emailAlreadyInUse => l10n.authErrorEmailInUse,
    AuthFailure.invalidEmail => l10n.emailInvalid,
    AuthFailure.weakPassword => l10n.authErrorWeakPassword,
    AuthFailure.tooManyRequests => l10n.authErrorTooManyRequests,
    AuthFailure.network => l10n.authErrorNetwork,
    AuthFailure.googleCancelled => l10n.googleCancelled,
    AuthFailure.googleUnavailable => l10n.googleUnavailable,
    AuthFailure.accountDisabled => l10n.accountDisabled,
    AuthFailure.accountHasPassword => l10n.accountHasPassword,
    AuthFailure.googleInUse => l10n.googleInUse,
    AuthFailure.googleOtherAccount => l10n.googleOtherAccount,
    AuthFailure.deletionUnfinished => l10n.deletionUnfinished,
    AuthFailure.identityExpired => l10n.identityExpired,
    AuthFailure.staffAccount => l10n.staffAccountClosedByManagement,
    AuthFailure.unknown => l10n.authErrorUnknown,
  };
}

extension EmailErrorMessage on EmailError {
  String message(AppLocalizations l10n) => switch (this) {
    EmailError.empty => l10n.emailRequired,
    EmailError.invalid => l10n.emailInvalid,
  };
}

extension PasswordErrorMessage on PasswordError {
  String message(AppLocalizations l10n) => switch (this) {
    PasswordError.empty => l10n.passwordRequired,
    PasswordError.tooShort => l10n.passwordTooShort(minPasswordLength),
  };
}

/// Wraps [text] in Unicode "first strong isolate" marks (FSI ... PDI).
///
/// Use it for data whose language can differ from the UI language, such as
/// Hebrew place names inside an English sentence. Without it, the bidi
/// algorithm can glue nearby numbers to the wrong run
/// ("14 · PLACE reporters" instead of "PLACE · 14 reporters").
String bidiIsolate(String text) => '\u2068$text\u2069';
