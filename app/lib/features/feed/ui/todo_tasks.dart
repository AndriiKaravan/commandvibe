import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The open days whose task this player has not done yet, newest first; none for someone who
/// does not play.
List<CalendarDay> todoDays(List<CalendarDay> days, GameProgress? progress) => [
  for (final day in days)
    if (day.state == DayState.open &&
        day.task != null &&
        progress?.dayOf(day.dayIndex)?.mine == false)
      day,
]..sort((a, b) => b.dayIndex - a.dayIndex);

/// The tasks still waiting, as cards that scroll sideways; nothing once all are done.
class TodoTasks extends StatelessWidget {
  const TodoTasks({
    super.key,
    required this.days,
    required this.today,
    required this.onOpen,
  });

  final List<CalendarDay> days;

  /// The current day's index; its number is filled to stand out.
  final int? today;
  final ValueChanged<CalendarDay> onOpen;

  static const _maxCardWidth = 360.0;
  static const _inset = AppSpacing.sm + 4;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) {
      return const SizedBox.shrink();
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final room = constraints.maxWidth - _inset * 2;
        // With more than one card the next one peeks in, which says there is more to the side.
        final width = days.length == 1
            ? room
            : math.min(_maxCardWidth, room * 0.86);
        return ScrollConfiguration(
          // A mouse drags the row too: the web has no finger.
          behavior: ScrollConfiguration.of(
            context,
          ).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
          child: SingleChildScrollView(
            key: const Key('todo-tasks'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(
              _inset,
              AppSpacing.sm,
              _inset,
              AppSpacing.sm,
            ),
            child: Row(
              spacing: AppSpacing.sm,
              children: [
                for (final day in days)
                  SizedBox(
                    width: width,
                    child: _TodoCard(
                      key: Key('todo-${day.dayIndex}'),
                      day: day,
                      isToday: day.dayIndex == today,
                      onTap: () => onOpen(day),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _TodoCard extends StatelessWidget {
  const _TodoCard({
    super.key,
    required this.day,
    required this.isToday,
    required this.onTap,
  });

  final CalendarDay day;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final task = day.task!;
    return Semantics(
      button: true,
      label: l10n.daySheetTitle(day.dayIndex + 1),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: GlassPanel(
          padding: const EdgeInsets.all(AppSpacing.sm + 4),
          child: Row(
            spacing: AppSpacing.sm + 4,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: isToday
                    ? scheme.primary
                    : scheme.primaryContainer,
                foregroundColor: isToday
                    ? scheme.onPrimary
                    : scheme.onPrimaryContainer,
                child: ExcludeSemantics(child: Text('${day.dayIndex + 1}')),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title.forLanguage(language),
                      style: text.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      task.description.forLanguage(language),
                      style: text.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
