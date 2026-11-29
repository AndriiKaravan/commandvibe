import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// The colours Telegram hands a Mini App, so the game looks native in the chat app.
@immutable
class TelegramColors {
  const TelegramColors({required this.background, required this.button});

  final Color background;
  final Color button;

  /// Null unless both colours are there and readable (`#rrggbb`).
  static TelegramColors? fromParams(Map<String, dynamic> params) {
    final background = _hex(params['bg_color']);
    final button = _hex(params['button_color']);
    return background == null || button == null
        ? null
        : TelegramColors(background: background, button: button);
  }

  static Color? _hex(Object? value) {
    if (value is! String || !RegExp(r'^#[0-9a-fA-F]{6}$').hasMatch(value)) {
      return null;
    }
    return Color(0xff000000 | int.parse(value.substring(1), radix: 16));
  }
}

/// The "Glass" theme of the matching brightness, on Telegram's background with its button colour.
ThemeData telegramTheme(TelegramColors colors) {
  final dark = colors.background.computeLuminance() < 0.5;
  final base = dark ? AppTheme.dark() : AppTheme.light();
  final onButton = colors.button.computeLuminance() < 0.5
      ? Colors.white
      : Colors.black;
  return base.copyWith(
    scaffoldBackgroundColor: colors.background,
    colorScheme: base.colorScheme.copyWith(
      surface: colors.background,
      primary: colors.button,
      onPrimary: onButton,
    ),
  );
}
