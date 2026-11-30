import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/features/calendar/ui/doors_grid.dart';
import 'package:commandvibe/features/calendar/ui/day_state.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// What the icons and colours of the day cards mean, one chip per state.
class DaysLegend extends StatelessWidget {
  const DaysLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final cell in DayCellState.values)
          _LegendChip(
            icon: DoorsGrid.iconOf(cell),
            label: DoorsGrid.labelOf(l10n, cell),
          ),
      ],
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: glass.border),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm + 2,
          vertical: AppSpacing.xs + 2,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(label, style: Theme.of(context).textTheme.bodySmall),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Your progress: 4 of 14 days done · 128 points · 3rd place"; nothing for someone who does not play.
class DaysProgressLine extends StatelessWidget {
  const DaysProgressLine({
    super.key,
    required this.progress,
    required this.points,
    required this.rank,
  });

  final GameProgress? progress;
  final int? points;
  final int? rank;

  @override
  Widget build(BuildContext context) {
    final current = progress;
    // The server sends no photo flags to someone who does not play.
    if (current == null || current.days.every((day) => day.mine == null)) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final done = current.days.where((day) => day.mine == true).length;
    final parts = [
      l10n.daysProgressDone(done, current.days.length),
      if (points != null) l10n.pointsShort(points!),
      if (rank != null) l10n.daysProgressPlace(rank!),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.glass.solidFill,
        border: Border.all(color: context.glass.border),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Text(
          '${l10n.daysProgressTitle}: ${parts.join(' · ')}',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
  }
}
