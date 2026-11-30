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
                _Day(day: day, isToday: day.dayIndex == current.currentDay),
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
  const _Day({required this.day, required this.isToday});

  final DayProgress day;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final ahead = day.mine == null;
    final done = day.mine ?? false;
    final (fill, border, mark) = isToday
        ? (glass.accentFill, glass.accent, null)
        : done
        ? (
            glass.success.withValues(alpha: 0.14),
            glass.success,
            Icon(Icons.check, size: 14, color: glass.success),
          )
        : ahead
        ? (
            glass.solidFill,
            glass.border,
            Icon(Icons.lock_outline, size: 14, color: glass.textSecondary),
          )
        : (glass.solidFill, glass.border, null);
    return Semantics(
      label: '${day.dayIndex + 1}',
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
