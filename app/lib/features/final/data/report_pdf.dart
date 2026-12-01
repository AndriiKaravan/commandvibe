import 'dart:typed_data';

import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

const _ink = PdfColor.fromInt(0xFF0E121D);
const _accent = PdfColor.fromInt(0xFF4B38C9);
const _soft = PdfColor.fromInt(0xFFE6E3FA);
const _muted = PdfColor.fromInt(0xFF5B6275);

/// One block of the PDF: a heading and its lines, the first one set big when [bigFirst].
class ReportPdfSection {
  const ReportPdfSection({
    required this.heading,
    required this.lines,
    this.bigFirst = false,
    this.bars,
  });

  final String heading;
  final List<String> lines;
  final bool bigFirst;

  /// A share from 0 to 1 under each line, for the days.
  final List<double>? bars;
}

/// What the PDF says, already in words: the same group numbers as the CSV and the report screen, no one by name.
class ReportPdfContent {
  const ReportPdfContent({
    required this.title,
    required this.subtitle,
    required this.privacy,
    required this.sections,
  });

  factory ReportPdfContent.from(
    HrReport report, {
    required AppLocalizations l10n,
    required String groupName,
    required DateTime generatedAt,
  }) {
    String percent(double share) => '${(share * 100).round()}%';
    final date = DateFormat('dd.MM.yyyy').format(generatedAt);
    final skipped = [...report.tasks]..sort((a, b) => a.done - b.done);
    String taskLine(({int dayIndex, String title, int done, int likes}) task) =>
        '${task.title} — ${l10n.reportPdfTaskLine(task.done, report.active, task.likes)}';
    return ReportPdfContent(
      title: '${l10n.reportTitle} · $groupName',
      subtitle:
          '${l10n.reportPdfDuration(report.days.length)} · ${l10n.reportPdfDate(date)}',
      privacy: l10n.reportPrivacy,
      sections: [
        ReportPdfSection(
          heading: l10n.reportEngagement,
          bigFirst: true,
          lines: [
            percent(report.playedShare),
            l10n.reportEngagementLine(
              report.played,
              report.active,
              report.joined,
            ),
            l10n.reportAverageDay(percent(report.averageShare)),
          ],
        ),
        if (report.departments.isNotEmpty || report.hiddenDepartments > 0)
          ReportPdfSection(
            heading: l10n.reportDepartments,
            lines: [
              for (final d in report.departments)
                l10n.reportDepartmentLine(
                  d.name,
                  percent(d.playedShare),
                  percent(d.averageShare),
                  d.active,
                ),
              if (report.hiddenDepartments > 0)
                l10n.reportDepartmentsHidden(report.hiddenDepartments),
            ],
          ),
        if (report.previous case final previous?)
          ReportPdfSection(
            heading: l10n.reportPrevious(previous.groupName),
            lines: [
              l10n.reportPreviousPlayed(
                percent(report.playedShare),
                percent(previous.playedShare),
              ),
              l10n.reportPreviousAverage(
                percent(report.averageShare),
                percent(previous.averageShare),
              ),
              l10n.reportPreviousPhotos(previous.photos, previous.days),
            ],
          ),
        if (report.days.isNotEmpty)
          ReportPdfSection(
            heading: l10n.reportDays,
            lines: [
              for (final day in report.days)
                [
                  l10n.daySheetTitle(day.dayIndex + 1),
                  percent(day.share),
                  l10n.reportPdfDayLikes(day.likes),
                ].join(' · '),
            ],
            bars: [for (final day in report.days) day.share],
          ),
        if (report.tasks.isNotEmpty)
          ReportPdfSection(
            heading: '${l10n.reportTasks}: ${l10n.reportPopular}',
            lines: [for (final task in report.tasks.take(3)) taskLine(task)],
          ),
        if (report.tasks.length > 3)
          ReportPdfSection(
            heading: '${l10n.reportTasks}: ${l10n.reportSkipped}',
            lines: [for (final task in skipped.take(3)) taskLine(task)],
          ),
      ],
    );
  }

  /// In the group's own language, not the organizer's: the file goes on to the group's HR.
  factory ReportPdfContent.forGroup(
    HrReport report,
    GroupSummary group, {
    required DateTime generatedAt,
  }) => ReportPdfContent.from(
    report,
    l10n: lookupAppLocalizations(Locale(group.language)),
    groupName: group.name,
    generatedAt: generatedAt,
  );

  final String title;
  final String subtitle;
  final String privacy;
  final List<ReportPdfSection> sections;
}

/// Roboto, because the PDF has to carry its own font for Cyrillic.
typedef ReportPdfFonts = ({Uint8List regular, Uint8List bold});

Future<Uint8List> buildReportPdf(
  ReportPdfContent content, {
  required ReportPdfFonts fonts,

  /// The brand mark (a PNG) drawn beside the name in the footer; without it the footer is text only.
  Uint8List? logo,
}) async {
  final mark = logo == null ? null : pw.MemoryImage(logo);
  final regular = pw.Font.ttf(ByteData.sublistView(fonts.regular));
  final bold = pw.Font.ttf(ByteData.sublistView(fonts.bold));
  final document = pw.Document(
    title: content.title,
    creator: 'CommandVibe',
    theme: pw.ThemeData.withFont(base: regular, bold: bold),
  );
  document.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 40, 40, 48),
      header: (context) =>
          context.pageNumber == 1 ? _banner(content) : pw.SizedBox.shrink(),
      footer: (context) => pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Row(
            children: [
              if (mark != null) ...[
                pw.ClipRRect(
                  horizontalRadius: 3,
                  verticalRadius: 3,
                  child: pw.Image(mark, width: 14, height: 14),
                ),
                pw.SizedBox(width: 5),
              ],
              pw.Text(
                'CommandVibe',
                style: pw.TextStyle(
                  fontSize: 9,
                  color: _accent,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ],
          ),
          pw.Text(
            '${context.pageNumber} / ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 9, color: _muted),
          ),
        ],
      ),
      build: (context) => [
        pw.SizedBox(height: 12),
        pw.Text(
          content.privacy,
          style: const pw.TextStyle(fontSize: 10, color: _muted),
        ),
        pw.SizedBox(height: 14),
        for (final section in content.sections) ..._section(section),
      ],
    ),
  );
  return document.save();
}

pw.Widget _banner(ReportPdfContent content) => pw.Container(
  width: double.infinity,
  padding: const pw.EdgeInsets.all(20),
  decoration: const pw.BoxDecoration(
    color: _ink,
    borderRadius: pw.BorderRadius.all(pw.Radius.circular(12)),
  ),
  child: pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(
        content.title,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 22,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
      pw.SizedBox(height: 6),
      pw.Text(
        content.subtitle,
        style: const pw.TextStyle(color: _soft, fontSize: 11),
      ),
    ],
  ),
);

/// Flat widgets, not one framed box: a long game must be able to break across pages.
List<pw.Widget> _section(ReportPdfSection section) => [
  pw.Container(
    width: double.infinity,
    margin: const pw.EdgeInsets.only(top: 10, bottom: 6),
    padding: const pw.EdgeInsets.only(bottom: 4),
    decoration: const pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: _soft, width: 1)),
    ),
    child: pw.Text(
      section.heading,
      style: pw.TextStyle(
        fontSize: 14,
        fontWeight: pw.FontWeight.bold,
        color: _accent,
      ),
    ),
  ),
  for (var i = 0; i < section.lines.length; i++)
    pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            section.lines[i],
            style: section.bigFirst && i == 0
                ? pw.TextStyle(fontSize: 30, fontWeight: pw.FontWeight.bold)
                : const pw.TextStyle(fontSize: 11),
          ),
          if (section.bars case final bars?) ...[
            pw.SizedBox(height: 3),
            _bar(bars[i]),
          ],
        ],
      ),
    ),
];

pw.Widget _bar(double share) => pw.LayoutBuilder(
  builder: (context, constraints) {
    final width = constraints!.maxWidth;
    return pw.Stack(
      children: [
        pw.Container(
          width: width,
          height: 6,
          decoration: const pw.BoxDecoration(
            color: _soft,
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(3)),
          ),
        ),
        pw.Container(
          width: width * share.clamp(0, 1),
          height: 6,
          decoration: const pw.BoxDecoration(
            color: _accent,
            borderRadius: pw.BorderRadius.all(pw.Radius.circular(3)),
          ),
        ),
      ],
    );
  },
);
