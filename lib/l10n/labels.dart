import '../models/issue.dart';
import '../models/user_role.dart';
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

extension UserRoleLabel on UserRole {
  String label(AppLocalizations l10n) => switch (this) {
    UserRole.resident => l10n.roleResident,
    UserRole.crew => l10n.roleCrew,
    UserRole.manager => l10n.roleManager,
  };
}

/// Wraps [text] in Unicode "first strong isolate" marks (FSI ... PDI).
///
/// Use it for data whose language can differ from the UI language, such as
/// Hebrew place names inside an English sentence. Without it, the bidi
/// algorithm can glue nearby numbers to the wrong run
/// ("14 · PLACE reporters" instead of "PLACE · 14 reporters").
String bidiIsolate(String text) => '\u2068$text\u2069';
