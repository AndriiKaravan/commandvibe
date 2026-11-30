import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Every day of the game in a small grid: the days the viewer did are ticked, today is marked and
/// the days ahead are locked. Opens the calendar.
class MiniCalendarCard extends StatelessWidget {
  const MiniCalendarCard({
    super.key,
    required this.progress,
    required this.onOpenCalendar,
  });

  final GameProgress? progress;
  final VoidCallback onOpenCalendar;

  @override
  Widget build(BuildContext context) {
    final current = progress;
    if (current == null || current.days.isEmpty) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    return AppCard(
      title: l10n.calendarTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              for (final day in current.days)
                _Day(
                  day: day,
                  isToday: day.dayIndex == current.currentDay,
                  // Before the game starts every day is still ahead.
                  isAhead:
                      current.currentDay == null ||
                      day.dayIndex > current.currentDay!,
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          AppButton.secondary(
            key: const Key('open-calendar-mini'),
            label: l10n.todayOpenCalendar,
            icon: Icons.arrow_forward,
            expand: true,
            onPressed: onOpenCalendar,
          ),
        ],
      ),
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.day, required this.isToday, required this.isAhead});

  final DayProgress day;
  final bool isToday;
  final bool isAhead;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final l10n = AppLocalizations.of(context);
    // `mine` is null for someone who does not play, so it says nothing about the days ahead.
    final done = day.mine == true;
    final (fill, border, mark) = isToday
        ? (glass.accentFill, glass.accent, null)
        : done
        ? (
            glass.success.withValues(alpha: 0.14),
            glass.success,
            Icon(Icons.check, size: 14, color: glass.success),
          )
        : isAhead
        ? (
            glass.solidFill,
            glass.border,
            Icon(Icons.lock_outline, size: 14, color: glass.textSecondary),
          )
        : (glass.solidFill, glass.border, null);
    return Semantics(
      // The bare number inside would only repeat it.
      excludeSemantics: true,
      label:
          '${l10n.dayNumber(day.dayIndex + 1)}, ${isToday
              ? l10n.miniDayToday
              : done
              ? l10n.miniDayDone
              : isAhead
              ? l10n.miniDayAhead
              : l10n.miniDayMissed}',
      child: Container(
        key: Key('mini-day-${day.dayIndex + 1}'),
        width: 40,
        height: 48,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          border: Border.all(color: border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${day.dayIndex + 1}',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: isToday ? glass.onAccent : null,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            ?mark,
          ],
        ),
      ),
    );
  }
}
