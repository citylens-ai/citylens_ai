import '../../l10n/app_localizations.dart';
import 'task_problem.dart';

extension ProblemReasonLabel on ProblemReason {
  String label(AppLocalizations l10n) => switch (this) {
    ProblemReason.missingMaterials => l10n.problemMissingMaterials,
    ProblemReason.contractor => l10n.problemContractor,
    ProblemReason.safety => l10n.problemSafety,
    ProblemReason.wrongPlace => l10n.problemWrongPlace,
    ProblemReason.notFound => l10n.problemNotFound,
    ProblemReason.other => l10n.problemOther,
  };
}
