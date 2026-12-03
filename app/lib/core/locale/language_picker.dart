import 'package:commandvibe/core/locale/app_language.dart';
import 'package:commandvibe/core/ui/setting_title.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The app's language as one row with a list of the two; until one is chosen the device decides.
class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key, required this.language});

  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: language,
      builder: (context, _) {
        return Row(
          children: [
            Expanded(
              child: SettingTitle(
                icon: Icons.language,
                title: l10n.appLanguage,
              ),
            ),
            DropdownButton<LanguageChoice>(
              key: const Key('app-language'),
              value: language.inUse(context),
              underline: const SizedBox.shrink(),
              items: [
                DropdownMenuItem(
                  value: LanguageChoice.ukrainian,
                  child: Text(l10n.languageUkrainian),
                ),
                DropdownMenuItem(
                  value: LanguageChoice.english,
                  child: Text(l10n.languageEnglish),
                ),
              ],
              onChanged: (choice) {
                if (choice != null) {
                  language.choose(choice);
                }
              },
            ),
          ],
        );
      },
    );
  }
}
