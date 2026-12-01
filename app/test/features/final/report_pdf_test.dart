import 'dart:io';

import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/features/final/data/report_pdf.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/l10n/generated/app_localizations_en.dart';
import 'package:commandvibe/l10n/generated/app_localizations_uk.dart';
import 'package:flutter_test/flutter_test.dart';

HrReport _report({bool departments = true, bool previous = true}) =>
    HrReport.fromJson({
      'engagement': {
        'joined': 12,
        'active': 11,
        'played': 9,
        'playedShare': 0.82,
        'averageShare': 0.7,
      },
      'days': [
        for (var i = 0; i < 3; i++)
          {
            'dayIndex': i,
            'done': 9 - i,
            'total': 11,
            'share': (9 - i) / 11,
            'likes': 4,
            if (i > 0) 'change': -0.1,
          },
      ],
      'tasks': [
        {'dayIndex': 0, 'title': 'Найсмішніша чашка', 'done': 9, 'likes': 20},
        {'dayIndex': 1, 'title': 'Вид з вікна', 'done': 7, 'likes': 8},
        {'dayIndex': 2, 'title': 'Улюблений куток', 'done': 5, 'likes': 3},
        {'dayIndex': 3, 'title': 'Обід', 'done': 2, 'likes': 1},
      ],
      if (departments)
        'departments': {
          'items': [
            {
              'name': 'Продажі',
              'active': 6,
              'played': 5,
              'playedShare': 0.83,
              'averageShare': 0.6,
            },
          ],
          'hidden': 1,
        },
      if (previous)
        'previous': {
          'groupName': 'Весна',
          'finishedAt': '2026-05-20T10:00:00.000Z',
          'days': 5,
          'active': 10,
          'playedShare': 0.6,
          'averageShare': 0.5,
          'photos': 40,
        },
    });

List<String> _texts(ReportPdfContent content) => [
  content.title,
  content.subtitle,
  for (final section in content.sections) ...[
    section.heading,
    ...section.lines,
  ],
];

void main() {
  group('ReportPdfContent', () {
    final generated = DateTime.utc(2026, 12, 1);

    test(
      'should write the group name, the numbers and the tasks in Ukrainian',
      () {
        final content = ReportPdfContent.from(
          _report(),
          l10n: AppLocalizationsUk(),
          groupName: 'Відділ продажів',
          generatedAt: generated,
        );
        final all = _texts(content).join('\n');

        expect(content.title, contains('Відділ продажів'));
        expect(all, contains('82%'));
        expect(all, contains('9 з 11'));
        expect(all, contains('Найсмішніша чашка'));
        expect(all, contains('Продажі'));
        expect(all, contains('Весна'));
        expect(all, contains('01.12.2026'));
      },
    );

    test('should speak the language of the group, not of the organizer', () {
      final content = ReportPdfContent.forGroup(
        _report(),
        const GroupSummary(
          id: 'g1',
          name: 'Sales',
          ownerUid: 'o',
          language: 'en',
        ),
        generatedAt: generated,
      );

      expect(content.title, 'HR report · Sales');
    });

    test('should write the same report in English', () {
      final content = ReportPdfContent.from(
        _report(),
        l10n: AppLocalizationsEn(),
        groupName: 'Sales',
        generatedAt: generated,
      );
      final all = _texts(content).join('\n');

      expect(all, contains('Engagement'));
      expect(all, contains('likes: 20'));
      expect(all, isNot(contains('Залучення')));
    });

    test('should leave out the sections that have no data', () {
      final content = ReportPdfContent.from(
        _report(departments: false, previous: false),
        l10n: AppLocalizationsUk(),
        groupName: 'Команда',
        generatedAt: generated,
      );
      final all = _texts(content).join('\n');

      expect(all, isNot(contains('Продажі')));
      expect(all, isNot(contains('Весна')));
      expect(content.sections.map((s) => s.heading), hasLength(4));
    });
  });

  group('buildReportPdf', () {
    final fonts = (
      regular: File('assets/fonts/Roboto-Regular.ttf').readAsBytesSync(),
      bold: File('assets/fonts/Roboto-Bold.ttf').readAsBytesSync(),
    );

    test('should make a PDF with Cyrillic text for a real report', () async {
      final content = ReportPdfContent.from(
        _report(),
        l10n: AppLocalizationsUk(),
        groupName: 'Відділ продажів',
        generatedAt: DateTime.utc(2026, 12, 1),
      );

      final bytes = await buildReportPdf(content, fonts: fonts);

      expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
      expect(bytes.length, greaterThan(10000));
    });

    test('should draw the brand mark in the footer when it is given', () async {
      final content = ReportPdfContent.from(
        _report(),
        l10n: AppLocalizationsUk(),
        groupName: 'Відділ продажів',
        generatedAt: DateTime.utc(2026, 12, 1),
      );
      final plain = await buildReportPdf(content, fonts: fonts);

      final branded = await buildReportPdf(
        content,
        fonts: fonts,
        logo: File('assets/brand/glass_mark.png').readAsBytesSync(),
      );

      expect(String.fromCharCodes(branded.sublist(0, 5)), '%PDF-');
      // The picture is stored in the file: the branded PDF is heavier by about its own size.
      expect(branded.length, greaterThan(plain.length + 5000));
    });

    test(
      'should still make a PDF when every optional section is missing',
      () async {
        final content = ReportPdfContent.from(
          _report(departments: false, previous: false),
          l10n: AppLocalizationsEn(),
          groupName: 'Team',
          generatedAt: DateTime.utc(2026, 12, 1),
        );

        final bytes = await buildReportPdf(content, fonts: fonts);

        expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
      },
    );
  });
}
