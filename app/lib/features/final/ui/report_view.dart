import 'dart:convert';

import 'package:commandvibe/core/platform/file_saver.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/features/final/ui/report_body.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:commandvibe/core/ui/status_message.dart';
import 'package:flutter/material.dart';

/// Organizer: the HR report, with a CSV for a spreadsheet.
class ReportView extends StatefulWidget {
  const ReportView({super.key, required this.groupId});

  final String groupId;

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.reportTitle),
        backgroundColor: Colors.transparent,
        actions: [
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
