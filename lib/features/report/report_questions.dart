import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// "Is the problem still there?", for a gallery photo that is old or has no
/// date (FR-73). Closing the question means no.
Future<bool> askIsStillThere(BuildContext context, DateTime? takenAt) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toLanguageTag();
  return _ask(
    context,
    title: l10n.oldPhotoTitle,
    text: takenAt == null
        ? l10n.oldPhotoNoDate
        : l10n.oldPhotoDate(DateFormat.yMd(locale).format(takenAt)),
    yes: l10n.oldPhotoYes,
    no: l10n.oldPhotoNo,
  );
}

/// "The AI found no issue in the photo. Send anyway?" (FR-74).
Future<bool> askSendAnyway(BuildContext context) {
  final l10n = AppLocalizations.of(context);
  return _ask(
    context,
    title: l10n.sendAnywayTitle,
    text: l10n.sendAnywayText,
    yes: l10n.sendAnyway,
    no: l10n.backToReport,
  );
}

Future<bool> _ask(
  BuildContext context, {
  required String title,
  required String text,
  required String yes,
  required String no,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(text),
        scrollable: true,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(no),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(yes),
          ),
        ],
      ),
    ) ??
    false;
