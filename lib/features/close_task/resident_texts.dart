import '../../models/issue.dart';

/// What a resident wrote in one report, for S-5 (SF-5, FR-20). On purpose
/// without the report's user id: the screen must not know who wrote it.
typedef ResidentText = ({String text, DateTime sentAt});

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
List<String> textsForCrew(Iterable<ResidentText> texts, Issue issue) {
  final seen = {
    for (final text in [
      issue.descriptionHe,
      issue.descriptionAr,
      ?issue.descriptionEn,
    ])
      _normal(text),
  };
  final newestFirst = texts.toList()
    ..sort((a, b) => b.sentAt.compareTo(a.sentAt));
  return [
    for (final (:text, sentAt: _) in newestFirst)
      if (_normal(text).isNotEmpty && seen.add(_normal(text))) text.trim(),
  ].take(maxResidentTexts).toList();
}

/// Without the differences nobody sees: spaces and line breaks.
String _normal(String text) => text.trim().replaceAll(RegExp(r'\s+'), ' ');
