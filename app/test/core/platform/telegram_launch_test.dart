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
}
