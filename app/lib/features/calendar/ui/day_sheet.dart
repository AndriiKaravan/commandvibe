import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/ui/adaptive_sheet.dart';
import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/photos/ui/my_photo_section.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// One day of the game: its task and the player's own photo, or the way to add one.
Future<void> showDaySheet(
  BuildContext context, {
  required String groupId,
  required CalendarDay day,
}) => showAdaptiveSheet<void>(
  context,
  builder: (_) => DaySheet(groupId: groupId, day: day),
  dialogBuilder: (_) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
    child: DayDetails(groupId: groupId, day: day),
  ),
);

class DaySheet extends StatelessWidget {
  const DaySheet({super.key, required this.groupId, required this.day});

  final String groupId;
  final CalendarDay day;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    // As tall as the day needs, so the button sits under the task, not in an empty sheet.
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * 0.9,
    ),
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      child: SafeArea(
        top: false,
        child: DayDetails(groupId: groupId, day: day),
      ),
    ),
  );
}

/// One day's task and my photo; in a sheet on a phone, in the side pane on a large screen.
class DayDetails extends StatelessWidget {
  const DayDetails({super.key, required this.groupId, required this.day});

  final String groupId;
  final CalendarDay day;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final text = Theme.of(context).textTheme;
    final task = day.task;
    final date = DateFormat.MMMMd(
      locale.toString(),
    ).format(DateTime.parse(day.date));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.daySheetTitle(day.dayIndex + 1), style: text.titleLarge),
        Text(
          date,
          style: text.bodySmall?.copyWith(color: context.glass.textSecondary),
        ),
        if (task != null) ...[
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.glass.accentFill,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: AppSpacing.xs + 2,
                ),
                child: Text(
                  task.title.forLanguage(locale.languageCode),
                  style: text.labelLarge?.copyWith(
                    color: context.glass.onAccent,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(task.description.forLanguage(locale.languageCode)),
        ],
        const SizedBox(height: 16),
        MyPhotoCard(groupId: groupId, dayIndex: day.dayIndex),
      ],
    );
  }
}
