import 'package:commandvibe/core/platform/link_opener.dart';
import 'package:commandvibe/core/ui/policy_links.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Opener implements LinkOpener {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return true;
  }
}

void main() {
  group('PolicyLinks', () {
    Future<_Opener> pump(WidgetTester tester, Locale locale) async {
      final opener = _Opener();
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: PolicyLinks(opener: opener)),
        ),
      );
      return opener;
    }

    testWidgets('should open the Ukrainian pages in the Ukrainian app', (
      tester,
    ) async {
      final opener = await pump(tester, const Locale('uk'));
      await tester.tap(find.text('Політика конфіденційності'));
      await tester.tap(find.text('Умови'));

      expect(opener.opened.map((u) => u.toString()), [
        'https://karavanstudio.dev/commandvibe/privacy/',
        'https://karavanstudio.dev/commandvibe/terms/',
      ]);
    });

    testWidgets('should open the /en/ pages in the English app', (
      tester,
    ) async {
      final opener = await pump(tester, const Locale('en'));
      await tester.tap(find.text('Privacy policy'));
      await tester.tap(find.text('Terms'));

      expect(opener.opened.map((u) => u.toString()), [
        'https://karavanstudio.dev/en/commandvibe/privacy/',
        'https://karavanstudio.dev/en/commandvibe/terms/',
      ]);
    });
  });
}
