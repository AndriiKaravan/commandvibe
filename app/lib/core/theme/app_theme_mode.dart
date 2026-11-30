import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _key = 'app_theme_mode';

/// Light, dark or the system's: the person's choice, kept on the device.
class AppThemeMode extends ValueNotifier<ThemeMode> {
  AppThemeMode._(this._prefs, super.value);

  factory AppThemeMode.load(SharedPreferences prefs) => AppThemeMode._(
    prefs,
    ThemeMode.values.firstWhere(
      (mode) => mode.name == prefs.getString(_key),
      orElse: () => ThemeMode.system,
    ),
  );

  final SharedPreferences _prefs;

  Future<void> choose(ThemeMode mode) async {
    value = mode;
    await _prefs.setString(_key, mode.name);
  }
}
