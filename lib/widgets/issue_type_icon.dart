import 'package:material_ui/material_ui.dart';

import '../models/issue.dart';

/// One icon per issue type, used in every list and card.
/// Kept in widgets/ (not in the model) because icons are UI.
extension IssueTypeIcon on IssueType {
  IconData get icon => switch (this) {
    IssueType.pothole => Icons.edit_road,
    IssueType.brokenLight => Icons.lightbulb_outline,
    IssueType.waste => Icons.delete_outline,
    IssueType.brokenSidewalk => Icons.directions_walk,
    IssueType.other => Icons.help_outline,
  };
}
