import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

String _percent(double share) => '${(share * 100).round()}%';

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
                Row(
                  spacing: 12,
                  children: [
                    SizedBox(
                      width: 72,
                      child: Text(l10n.daySheetTitle(day.dayIndex + 1)),
                    ),
                    Expanded(
                      child: LinearProgressIndicator(
                        value: day.share,
                        minHeight: 10,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        _percent(day.share),
                        textAlign: TextAlign.end,
                      ),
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
    return Row(
      spacing: 12,
      children: [
        Expanded(child: Text(task.title)),
        Text(l10n.reportTaskLine(task.done, total, task.likes)),
      ],
    );
  }
}
