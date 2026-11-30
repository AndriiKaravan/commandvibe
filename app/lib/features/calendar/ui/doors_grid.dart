import 'dart:math' as math;

import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/calendar/ui/day_state.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The calendar of the game as cards: the day, its task when the server shows it, and its state.
/// Closed days do nothing when tapped.
class DoorsGrid extends StatelessWidget {
  const DoorsGrid({
    super.key,
    required this.days,
    required this.progress,
    required this.now,
    required this.onOpen,
  });

  final List<CalendarDay> days;
  final GameProgress? progress;
  final DateTime now;
  final void Function(CalendarDay day) onOpen;

  /// The icon of a card in a state; the legend uses the same one.
  static IconData iconOf(DayCellState cell) => switch (cell) {
    DayCellState.closed => Icons.lock,
    DayCellState.open => Icons.lock_open,
    DayCellState.canStillDo => Icons.add_a_photo,
    DayCellState.doneOnTime => Icons.check_circle,
    DayCellState.revealed => Icons.photo_library,
  };

  static String labelOf(AppLocalizations l10n, DayCellState cell) =>
      switch (cell) {
        DayCellState.closed => l10n.dayStateClosed,
        DayCellState.open => l10n.dayStateOpen,
        DayCellState.canStillDo => l10n.dayStateCanDo,
        DayCellState.doneOnTime => l10n.dayStateDone,
        DayCellState.revealed => l10n.dayStateRevealed,
      };

  /// Cards about 200 px wide, two to a row at the least.
  static const _cardWidth = 200.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final columns = math.max(
        2,
        ((constraints.maxWidth + AppSpacing.sm) / (_cardWidth + AppSpacing.sm))
            .floor(),
      );
      final width =
          (constraints.maxWidth - AppSpacing.sm * (columns - 1)) / columns;
      return Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          for (final day in days)
            SizedBox(
              width: width,
              child: _Door(
                day: day,
                isToday: day.dayIndex == progress?.currentDay,
                cell: dayCellState(
                  state: day.state,
                  mine: progress?.dayOf(day.dayIndex)?.mine,
                  now: now,
                  revealAt: day.revealAt,
                ),
                onOpen: onOpen,
              ),
            ),
        ],
      );
    },
  );
}

class _Door extends StatelessWidget {
  const _Door({
    required this.day,
    required this.cell,
    required this.isToday,
    required this.onOpen,
  });

  final CalendarDay day;
  final DayCellState cell;
  final bool isToday;
  final void Function(CalendarDay day) onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    final text = Theme.of(context).textTheme;
    final closed = cell == DayCellState.closed;
    final language = Localizations.localeOf(context).languageCode;
    final title = day.task?.title.forLanguage(language);
    final done =
        cell == DayCellState.doneOnTime || cell == DayCellState.revealed;
    final stateColor = done ? glass.success : glass.textSecondary;
    return Semantics(
      button: !closed,
      label:
          '${l10n.daySheetTitle(day.dayIndex + 1)}, ${DoorsGrid.labelOf(l10n, cell)}${isToday ? ', ${l10n.daysToday}' : ''}',
      onTap: closed ? null : () => onOpen(day),
      excludeSemantics: true,
      child: Material(
        key: Key('door-${day.dayIndex}'),
        color: closed ? glass.fill : glass.solidFill,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: closed ? null : () => onOpen(day),
          child: Container(
            constraints: const BoxConstraints(minHeight: 112),
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: isToday ? glass.accent : glass.border,
                width: isToday ? 2 : 1,
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Wraps instead of squeezing: at a large text size "Today" drops under the day.
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  children: [
                    Text(
                      l10n.daySheetTitle(day.dayIndex + 1),
                      style: text.bodySmall?.copyWith(
                        color: isToday ? glass.accent : glass.textSecondary,
                        fontWeight: isToday ? FontWeight.w700 : null,
                      ),
                    ),
                    if (isToday)
                      Text(
                        l10n.daysToday,
                        style: text.labelSmall?.copyWith(
                          color: glass.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  title ?? '',
                  style: text.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Icon(DoorsGrid.iconOf(cell), size: 16, color: stateColor),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: Text(
                        DoorsGrid.labelOf(l10n, cell),
                        style: text.bodySmall?.copyWith(color: stateColor),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
