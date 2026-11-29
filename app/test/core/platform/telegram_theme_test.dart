import 'package:commandvibe/core/platform/telegram_launch.dart';
import 'package:commandvibe/core/theme/telegram_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Uri _launch(String themeJson) => Uri.parse(
  'https://app.test/#tgWebAppData=hash%3Dabc&tgWebAppThemeParams=${Uri.encodeComponent(themeJson)}',
);

void main() {
  group('Telegram theme', () {
    test('should read the colours Telegram passes to the Mini App', () {
      final launch = TelegramLaunch.from(
        _launch(
          '{"bg_color":"#17212b","button_color":"#5288c1","text_color":"#f5f5f5"}',
        ),
      )!;

      expect(launch.theme?.background, const Color(0xff17212b));
      expect(launch.theme?.button, const Color(0xff5288c1));
    });

    test('should build a dark theme on a dark Telegram background', () {
      const colors = TelegramColors(
        background: Color(0xff17212b),
        button: Color(0xff5288c1),
      );

      final theme = telegramTheme(colors);

      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, const Color(0xff17212b));
    });

    test('should ignore broken theme data', () {
      final launch = TelegramLaunch.from(_launch('not json'))!;
      expect(launch.theme, isNull);
    });
  });
}
