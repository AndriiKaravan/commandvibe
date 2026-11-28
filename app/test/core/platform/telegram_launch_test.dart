import 'package:commandvibe/core/platform/telegram_launch.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TelegramLaunch', () {
    test(
      'should read the signed init data and the invite token from the fragment',
      () {
        final launch = TelegramLaunch.from(
          Uri.parse(
            'https://commandvibe.karavanstudio.dev/#tgWebAppData=query_id%3DAA%26user%3D%257B%2522id%2522%253A1%257D%26hash%3Dabc'
            '&tgWebAppVersion=8.0&tgWebAppStartParam=abcdefghij0123456789',
          ),
        );
        expect(launch, isNotNull);
        expect(
          launch!.initData,
          'query_id=AA&user=%7B%22id%22%3A1%7D&hash=abc',
        );
        expect(launch.inviteToken, 'abcdefghij0123456789');
      },
    );

    test('should be absent for a normal page load', () {
      expect(
        TelegramLaunch.from(
          Uri.parse('https://commandvibe.karavanstudio.dev/join?t=x'),
        ),
        isNull,
      );
    });

    test('should ignore a start parameter that is not an invite token', () {
      final launch = TelegramLaunch.from(
        Uri.parse(
          'https://x.dev/#tgWebAppData=hash%3Da&tgWebAppStartParam=short',
        ),
      );
      expect(launch!.inviteToken, isNull);
    });
  });

  group('TelegramLaunchReader', () {
    final telegramUrl = Uri.parse(
      'https://app.test/join#tgWebAppData=query_id%3D1%26hash%3Dabc&tgWebAppStartParam=abcdefghijklmnop',
    );

    test('should read once and then wipe the init data from the address', () {
      var reads = 0;
      var clears = 0;
      final reader = TelegramLaunchReader(
        base: () {
          reads++;
          return telegramUrl;
        },
        clearFragment: () => clears++,
      );

      final first = reader.launch;
      final second = reader.launch;

      expect(first?.initData, 'query_id=1&hash=abc');
      expect(identical(first, second), isTrue);
      expect(reads, 1);
      expect(clears, 1);
    });

    test('should leave an ordinary address alone', () {
      var clears = 0;
      final reader = TelegramLaunchReader(
        base: () => Uri.parse('https://app.test/join?t=abc#section'),
        clearFragment: () => clears++,
      );

      expect(reader.launch, isNull);
      expect(clears, 0);
    });
  });
}
