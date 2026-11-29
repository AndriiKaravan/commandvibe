import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

String _percent(double share) => '${(share * 100).round()}%';

/// Percentage points against the day before, with a real minus sign.
String _change(double change) {
  final points = (change * 100).round();
  return points > 0
      ? '+$points'
      : points < 0
      ? '−${-points}'
      : '±0';
}

/// The three numbers of the HR report: engagement, activity by day, the tasks.
class ReportBody extends StatelessWidget {
  const ReportBody({super.key, required this.report});

  final HrReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final skipped = [...report.tasks]..sort((a, b) => a.done - b.done);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text(l10n.reportPrivacy, style: text.bodySmall),
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Text(l10n.reportEngagement, style: text.titleLarge),
              Text(
                _percent(report.playedShare),
                style: text.displaySmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              Text(
                l10n.reportEngagementLine(
                  report.played,
                  report.active,
                  report.joined,
                ),
              ),
              Text(l10n.reportAverageDay(_percent(report.averageShare))),
            ],
          ),
        ),
        if (report.departments.isNotEmpty || report.hiddenDepartments > 0)
          GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text(l10n.reportDepartments, style: text.titleLarge),
                for (final department in report.departments)
                  Text(
                    l10n.reportDepartmentLine(
                      department.name,
                      _percent(department.playedShare),
                      _percent(department.averageShare),
                      department.active,
                    ),
                  ),
                if (report.hiddenDepartments > 0)
                  Text(
                    l10n.reportDepartmentsHidden(report.hiddenDepartments),
                    style: text.bodySmall,
                  ),
              ],
            ),
          ),
        if (report.previous case final previous?)
          GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Text(
                  l10n.reportPrevious(previous.groupName),
                  style: text.titleLarge,
                ),
                Text(
                  l10n.reportPreviousPlayed(
                    _percent(report.playedShare),
                    _percent(previous.playedShare),
                  ),
                ),
                Text(
                  l10n.reportPreviousAverage(
                    _percent(report.averageShare),
                    _percent(previous.averageShare),
                  ),
                ),
                Text(l10n.reportPreviousPhotos(previous.photos, previous.days)),
              ],
            ),
          ),
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(l10n.reportDays, style: text.titleLarge),
              for (final day in report.days)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 4,
                  children: [
                    Text(
                      [
                        l10n.daySheetTitle(day.dayIndex + 1),
                        _percent(day.share),
                        if (day.change != null) _change(day.change!),
                        l10n.reportDayLikes(day.likes),
                      ].join(' · '),
                    ),
                    LinearProgressIndicator(
                      value: day.share,
                      minHeight: 10,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ],
                ),
            ],
          ),
        ),
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(l10n.reportTasks, style: text.titleLarge),
              Text(l10n.reportPopular, style: text.titleSmall),
              for (final task in report.tasks.take(3))
                _TaskRow(task: task, total: report.active),
              if (report.tasks.length > 3) ...[
                Text(l10n.reportSkipped, style: text.titleSmall),
                for (final task in skipped.take(3))
                  _TaskRow(task: task, total: report.active),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _TaskRow extends StatelessWidget {
  const _TaskRow({required this.task, required this.total});

  final ({int dayIndex, String title, int done, int likes}) task;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(task.title),
        Text(
          l10n.reportTaskLine(task.done, total, task.likes),
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
