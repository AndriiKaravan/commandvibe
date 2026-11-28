import 'package:commandvibe/core/app_config.dart';
import 'package:commandvibe/core/platform/link_opener.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Links to the privacy policy and the terms, in the language of the app.
class PolicyLinks extends StatelessWidget {
  const PolicyLinks({super.key, required this.opener});

  final LinkOpener opener;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    return Wrap(
      children: [
        TextButton(
          onPressed: () => opener.open(AppConfig.privacyUri(language)),
          child: Text(l10n.joinConsentPrivacy),
        ),
        TextButton(
          onPressed: () => opener.open(AppConfig.termsUri(language)),
          child: Text(l10n.joinConsentTerms),
        ),
      ],
    );
  }
}
