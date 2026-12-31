import '../../models/issue.dart';

/// What the crew needs of one report: the text (SF-5, FR-20) and the ids of
/// its photos, the main one first (FR-76). On purpose without the report's
/// user id: the screen must not know who sent it.
typedef IssueReport = ({String text, DateTime sentAt, List<String> photoIds});

/// How many texts S-5 shows.
const int maxResidentTexts = 3;

/// How many reports one opening of S-5 may read (free Firestore quota).
const int maxReportsRead = 20;

/// The newest [maxResidentTexts] texts that tell the crew something new: not
/// empty, not the AI text of [issue] (S-6 fills it in, so many residents send
/// it unchanged) and not the same text twice.
///
/// The text of a merged report may still be from the AI: it described another
/// photo, and that AI text is not saved anywhere, so it cannot be recognised.
List<String> textsForCrew(Iterable<IssueReport> reports, Issue issue) {
  final seen = {
    for (final text in [
      issue.descriptionHe,
      issue.descriptionAr,
      ?issue.descriptionEn,
    ])
      _normal(text),
  };
  final newestFirst = reports.toList()
    ..sort((a, b) => b.sentAt.compareTo(a.sentAt));
  return [
    for (final (:text, sentAt: _, photoIds: _) in newestFirst)
      if (_normal(text).isNotEmpty && seen.add(_normal(text))) text.trim(),
  ].take(maxResidentTexts).toList();
}

/// The photos of [issue], each one once: first its own photo, then the others
/// of the report that opened it, then the photos of the reports that joined
/// it, oldest first.
List<String> photosForStaff(Iterable<IssueReport> reports, Issue issue) {
  final oldestFirst = reports.toList()
    ..sort((a, b) => a.sentAt.compareTo(b.sentAt));
  bool isFirst(IssueReport report) => report.photoIds.contains(issue.photoId);
  return {
    ?issue.photoId,
    for (final report in oldestFirst)
      if (isFirst(report)) ...report.photoIds,
    for (final report in oldestFirst)
      if (!isFirst(report)) ...report.photoIds,
  }.toList();
}

/// Without the differences nobody sees: spaces and line breaks.
String _normal(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ');
