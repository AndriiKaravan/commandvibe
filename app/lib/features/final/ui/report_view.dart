import 'dart:convert';

import 'package:commandvibe/core/platform/file_saver.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/features/final/data/report_pdf.dart';
import 'package:commandvibe/features/final/ui/report_body.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:commandvibe/core/ui/status_message.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A view of the asset, not of the whole buffer it may sit in.
Uint8List _bytes(ByteData data) =>
    data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);

/// Organizer: the HR report, with a CSV for a spreadsheet and a PDF for HR.
class ReportView extends StatefulWidget {
  const ReportView({super.key, required this.groupId, this.onSave = saveFile});

  final String groupId;
  final FileSaver onSave;

  @override
  State<ReportView> createState() => _ReportViewState();
}

class _ReportViewState extends State<ReportView> {
  Future<HrReport>? _report;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _report ??= ServicesScope.of(context).finals.report(widget.groupId);
  }

  Future<void> _csv() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final csv = await ServicesScope.of(
        context,
      ).finals.reportCsv(widget.groupId);
      await saveFile(utf8.encode(csv), 'commandvibe-report.csv', 'text/csv');
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.genericError)));
    }
  }

  /// The brand mark of the footer; without it the PDF still gets made.
  Future<Uint8List?> _logo() async {
    try {
      return _bytes(await rootBundle.load('assets/brand/glass_mark.png'));
    } on Exception {
      return null;
    }
  }

  /// The PDF speaks the group's language, not the organizer's, because it goes to the group's HR.
  Future<void> _pdf() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final services = ServicesScope.of(context);
    try {
      final report = await _report!;
      final group = await services.groups.group(widget.groupId);
      final regular = await rootBundle.load('assets/fonts/Roboto-Regular.ttf');
      final bold = await rootBundle.load('assets/fonts/Roboto-Bold.ttf');
      final logo = await _logo();
      final bytes = await buildReportPdf(
        ReportPdfContent.forGroup(report, group, generatedAt: DateTime.now()),
        fonts: (regular: _bytes(regular), bold: _bytes(bold)),
        logo: logo,
      );
      await widget.onSave(bytes, 'commandvibe-report.pdf', 'application/pdf');
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.genericError)));
    } on Error {
      messenger.showSnackBar(SnackBar(content: Text(l10n.genericError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reportTitle),
        backgroundColor: Colors.transparent,
        actions: [
          TextButton.icon(
            key: const Key('report-pdf'),
            onPressed: _pdf,
            icon: const Icon(Icons.picture_as_pdf),
            label: Text(l10n.reportPdf),
          ),
          TextButton.icon(
            key: const Key('report-csv'),
            onPressed: _csv,
            icon: const Icon(Icons.download),
            label: Text(l10n.reportCsv),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: singleColumnMaxWidth),
            child: FutureBuilder<HrReport>(
              future: _report,
              builder: (context, snapshot) => switch (snapshot) {
                AsyncSnapshot(:final data?) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [ReportBody(report: data)],
                ),
                AsyncSnapshot(hasError: true) => LoadFailedMessage(
                  onRetry: () => setState(
                    () => _report = ServicesScope.of(
                      context,
                    ).finals.report(widget.groupId),
                  ),
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ),
        ),
      ),
    );
  }
}
