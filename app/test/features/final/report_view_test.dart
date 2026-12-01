import 'dart:async';
import 'dart:typed_data';

import 'package:commandvibe/core/platform/file_saver.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/features/final/ui/report_view.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_app.dart';

FakeBackend _backend({String language = 'uk'}) => FakeBackend({
  'GET /groups/g1': (_) => groupJson(language: language),
  'GET /groups/g1/report': (_) => {
    'engagement': {
      'joined': 3,
      'active': 3,
      'played': 2,
      'playedShare': 0.67,
      'averageShare': 0.5,
    },
    'days': [
      {'dayIndex': 0, 'done': 2, 'total': 3, 'share': 0.67},
    ],
    'tasks': [
      {'dayIndex': 0, 'title': 'Кава', 'done': 2, 'likes': 1},
    ],
  },
});

Future<void> _pump(
  WidgetTester tester,
  FakeBackend backend,
  FileSaver onSave,
) async {
  tester.view.physicalSize = const Size(1200, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final services = await fakeServices(backend, organizer: true);
  await tester.pumpWidget(
    ServicesScope(
      services: services,
      child: MaterialApp(
        theme: AppTheme.light(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('uk'),
        home: ReportView(groupId: 'g1', onSave: onSave),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Taps the PDF button and waits for the file the screen hands to the saver. The tap runs on the test clock, so
/// the clock has to move while the real work (assets, the PDF itself) goes on.
Future<({String name, Uint8List bytes})> _download(WidgetTester tester) async {
  final saved = Completer<({String name, Uint8List bytes})>();
  _onSave = (bytes, name, _) async =>
      saved.complete((name: name, bytes: bytes));
  await tester.tap(find.byKey(const Key('report-pdf')));
  for (var i = 0; i < 200 && !saved.isCompleted; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
  }
  return saved.future;
}

FileSaver _onSave = (_, _, _) async {};

void main() {
  group('ReportView', () {
    testWidgets('should save the report as a PDF next to the CSV', (
      tester,
    ) async {
      await _pump(tester, _backend(), (b, n, m) => _onSave(b, n, m));

      final file = await _download(tester);

      expect(find.byKey(const Key('report-csv')), findsOneWidget);
      expect(file.name, 'commandvibe-report.pdf');
      expect(String.fromCharCodes(file.bytes.sublist(0, 5)), '%PDF-');
    });

    testWidgets('should say so when the PDF cannot be made', (tester) async {
      await _pump(tester, FakeBackend({}), (_, _, _) async {});

      await tester.tap(find.byKey(const Key('report-pdf')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(SnackBar), findsOneWidget);
    });
  });
}
