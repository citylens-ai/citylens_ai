import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';

/// When a report was sent (S-7): "today, 08:30", "yesterday, 20:45", or the
/// date and the time. In the time zone of the phone.
String reportDateText(
  AppLocalizations l10n,
  DateTime createdAt, {
  DateTime? now,
}) {
  final sent = createdAt.toLocal();
  final today = (now ?? DateTime.now()).toLocal();
  // The same in the three languages: 24 hours, two digits.
  final time = DateFormat('HH:mm', 'en').format(sent);
  bool isDay(DateTime day) =>
      sent.year == day.year && sent.month == day.month && sent.day == day.day;

  if (isDay(today)) return l10n.dateToday(time);
  // Not "24 hours ago": a day can have 23 or 25 hours (summer time).
  if (isDay(DateTime(today.year, today.month, today.day - 1))) {
    return l10n.dateYesterday(time);
  }
  // useNativeDigits: Arabic also shows 0-9, like the rest of the app.
  final date = DateFormat.yMMMd(l10n.localeName)..useNativeDigits = false;
  return l10n.dateAndTime(date.format(sent), time);
}

/// Only the day, for "me too" (SF-22), where no time is saved.
String reportDayText(AppLocalizations l10n, DateTime day) =>
    (DateFormat.yMMMd(l10n.localeName)..useNativeDigits = false).format(day);
