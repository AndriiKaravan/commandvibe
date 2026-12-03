import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum LanguageChoice { device, ukrainian, english }

const _key = 'app_language';

/// The person's language choice; null [value] means the device decides.
class AppLanguage extends ValueNotifier<Locale?> {
  AppLanguage._(this._prefs, this._choice) : super(_localeOf(_choice));

  factory AppLanguage.load(SharedPreferences prefs) => AppLanguage._(
    prefs,
    LanguageChoice.values.firstWhere(
      (choice) => choice.name == prefs.getString(_key),
      orElse: () => LanguageChoice.device,
    ),
  );

  final SharedPreferences _prefs;
  LanguageChoice _choice;

  LanguageChoice get choice => _choice;

  /// The one of the two languages shown now, chosen by the person or by the device.
  LanguageChoice inUse(BuildContext context) => switch (_choice) {
    LanguageChoice.device =>
      Localizations.localeOf(context).languageCode == 'en'
          ? LanguageChoice.english
          : LanguageChoice.ukrainian,
    final chosen => chosen,
  };

  /// The language the person sees now, for what the app tells the server.
  String languageCode(BuildContext context) =>
      (value ?? Localizations.localeOf(context)).languageCode;

  Future<void> choose(LanguageChoice choice) async {
    _choice = choice;
    value = _localeOf(choice);
    await _prefs.setString(_key, choice.name);
  }

  static Locale? _localeOf(LanguageChoice choice) => switch (choice) {
    LanguageChoice.device => null,
    LanguageChoice.ukrainian => const Locale('uk'),
    LanguageChoice.english => const Locale('en'),
  };
}
