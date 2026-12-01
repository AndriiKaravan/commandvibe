import 'package:commandvibe/features/comments/ui/comment_time.dart';
import 'package:commandvibe/l10n/generated/app_localizations_en.dart';
import 'package:commandvibe/l10n/generated/app_localizations_uk.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('uk');
    await initializeDateFormatting('en');
  });

  group('commentTimeLabel', () {
    // A local time, so that "today" and "yesterday" mean the person's own days whatever the machine's zone.
    final now = DateTime(2026, 12, 2, 15, 30);
    String uk(DateTime at) =>
        commentTimeLabel(at, now, AppLocalizationsUk(), 'uk');
    String en(DateTime at) =>
        commentTimeLabel(at, now, AppLocalizationsEn(), 'en');

    test(
      'should say just now for the first minute and for a clock a little ahead',
      () {
        expect(uk(now.subtract(const Duration(seconds: 20))), 'щойно');
        expect(uk(now.add(const Duration(seconds: 30))), 'щойно');
      },
    );

    test('should count minutes within the hour', () {
      expect(uk(now.subtract(const Duration(minutes: 5))), '5 хв');
      expect(en(now.subtract(const Duration(minutes: 59))), '59 min');
    });

    test('should show the time for earlier today', () {
      expect(uk(DateTime(2026, 12, 2, 9, 5)), '09:05');
      expect(en(DateTime(2026, 12, 2, 12, 32)), '12:32');
    });

    test('should say yesterday with the time', () {
      expect(uk(DateTime(2026, 12, 1, 14, 32)), 'вчора 14:32');
      expect(en(DateTime(2026, 12, 1, 23, 50)), 'yesterday 23:50');
    });

    test('should count minutes, not yesterday, just after midnight', () {
      expect(
        commentTimeLabel(
          DateTime(2026, 12, 1, 23, 50),
          DateTime(2026, 12, 2, 0, 20),
          AppLocalizationsUk(),
          'uk',
        ),
        '30 хв',
      );
    });

    test('should keep counting whole calendar days over a clock change', () {
      // 2026-03-29: Europe/Kyiv puts the clocks forward, a 23-hour day. The days are compared as dates.
      final springNow = DateTime(2026, 3, 29, 15);
      expect(
        commentTimeLabel(
          DateTime(2026, 3, 28, 10),
          springNow,
          AppLocalizationsUk(),
          'uk',
        ),
        'вчора 10:00',
      );
      expect(
        commentTimeLabel(
          DateTime(2026, 3, 27, 10),
          springNow,
          AppLocalizationsUk(),
          'uk',
        ),
        '27 бер.',
      );
    });

    test('should give the date for older comments', () {
      expect(uk(DateTime(2026, 12, 1, 8)), 'вчора 08:00');
      expect(uk(DateTime(2026, 11, 28, 8)), '28 лист.');
      expect(en(DateTime(2026, 11, 28, 8)), 'Nov 28');
    });

    test('should add the year for another year', () {
      // intl separates the parts with no-break spaces.
      expect(
        uk(DateTime(2025, 12, 31, 8)).replaceAll(RegExp(r'\s'), ' '),
        '31 груд. 2025 р.',
      );
    });

    test(
      'should read a time given in UTC as the same moment in the local day',
      () {
        final local = DateTime(2026, 12, 2, 9, 5);

        expect(uk(local.toUtc()), uk(local));
      },
    );
  });
}
