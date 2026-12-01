import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:intl/intl.dart';

/// When a comment was written, short: "just now", "5 min", "14:32" today, "yesterday 14:32", "1 Dec" before.
///
/// Both moments are read in the person's own time zone, so "today" is their today.
String commentTimeLabel(
  DateTime createdAt,
  DateTime now,
  AppLocalizations l10n,
  String locale,
) {
  final at = createdAt.toLocal();
  final current = now.toLocal();
  final age = current.difference(at);
  // A clock a little ahead of the server's would otherwise give a negative age.
  if (age < const Duration(minutes: 1)) {
    return l10n.commentJustNow;
  }
  if (age < const Duration(hours: 1)) {
    return l10n.commentMinutesAgo(age.inMinutes);
  }
  final time = DateFormat.Hm(locale).format(at);
  // Calendar days compared in UTC: a local day is 23 or 25 hours long when the clocks change.
  final daysAgo = DateTime.utc(
    current.year,
    current.month,
    current.day,
  ).difference(DateTime.utc(at.year, at.month, at.day)).inDays;
  if (daysAgo == 0) {
    return time;
  }
  if (daysAgo == 1) {
    return l10n.commentYesterday(time);
  }
  return at.year == current.year
      ? DateFormat.MMMd(locale).format(at)
      : DateFormat.yMMMd(locale).format(at);
}
