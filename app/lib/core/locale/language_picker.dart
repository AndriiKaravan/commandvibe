import 'package:commandvibe/core/locale/app_language.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The person's language: the device's, Ukrainian or English; kept on this device.
class LanguagePicker extends StatelessWidget {
  const LanguagePicker({super.key, required this.language});

  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: language,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(l10n.appLanguage, style: Theme.of(context).textTheme.titleSmall),
          SegmentedButton<LanguageChoice>(
            key: const Key('app-language'),
            segments: [
              ButtonSegment(
                value: LanguageChoice.device,
                label: Text(l10n.languageDevice),
              ),
              ButtonSegment(
                value: LanguageChoice.ukrainian,
                label: Text(l10n.languageUkrainian),
              ),
              ButtonSegment(
                value: LanguageChoice.english,
                label: Text(l10n.languageEnglish),
              ),
            ],
            selected: {language.choice},
            onSelectionChanged: (choice) => language.choose(choice.first),
          ),
        ],
      ),
    );
  }
}
