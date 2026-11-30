import 'package:commandvibe/core/update/build_watch.dart';
import 'package:commandvibe/core/update/new_version_banner.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Probe implements BuildProbe {
  _Probe(this.fingerprints);

  final List<String?> fingerprints;
  int calls = 0;

  @override
  Future<String?> fingerprint() async =>
      fingerprints[calls < fingerprints.length ? calls++ : calls - 1];
}

void main() {
  group('BuildWatch', () {
    test(
      'should stay quiet while the build on the server is the same',
      () async {
        final watch = BuildWatch(_Probe(['a', 'a', 'a']));
        addTearDown(watch.dispose);
        await watch.start();

        await watch.check();
        await watch.check();

        expect(watch.isStale, isFalse);
      },
    );

    test(
      'should say the page is stale once the server has a new build',
      () async {
        final watch = BuildWatch(_Probe(['a', 'a', 'b']));
        addTearDown(watch.dispose);
        var told = 0;
        watch.addListener(() => told++);
        await watch.start();

        await watch.check();
        expect(watch.isStale, isFalse);
        await watch.check();

        expect(watch.isStale, isTrue);
        expect(told, 1);
      },
    );

    test('should not cry wolf when the server cannot be reached', () async {
      final watch = BuildWatch(_Probe(['a', null, 'a']));
      addTearDown(watch.dispose);
      await watch.start();

      await watch.check();
      await watch.check();

      expect(watch.isStale, isFalse);
    });

    test(
      'should have no baseline to compare with when the first look fails',
      () async {
        final watch = BuildWatch(_Probe([null, 'b']));
        addTearDown(watch.dispose);
        await watch.start();

        await watch.check();

        expect(watch.isStale, isFalse);
      },
    );

    test('should keep saying stale once it has said so', () async {
      final watch = BuildWatch(_Probe(['a', 'b', 'a']));
      addTearDown(watch.dispose);
      await watch.start();

      await watch.check();
      await watch.check();

      expect(watch.isStale, isTrue);
    });
  });

  group('NewVersionBanner', () {
    Future<void> pump(
      WidgetTester tester,
      BuildWatch watch,
      VoidCallback onReload,
    ) => tester.pumpWidget(
      MaterialApp(
        locale: const Locale('uk'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: NewVersionBanner(watch: watch, onReload: onReload),
        ),
      ),
    );

    testWidgets('should offer a reload only when the build is stale', (
      tester,
    ) async {
      final watch = BuildWatch(_Probe(['a', 'b']));
      var reloads = 0;
      await watch.start();
      await pump(tester, watch, () => reloads++);
      expect(find.byKey(const Key('new-version-reload')), findsNothing);

      await tester.runAsync(watch.check);
      await tester.pump();
      expect(find.text('Вийшла нова версія гри.'), findsOneWidget);

      await tester.tap(find.byKey(const Key('new-version-reload')));
      expect(reloads, 1);
      // The timer must be gone before the test ends.
      watch.dispose();
    });
  });
}
