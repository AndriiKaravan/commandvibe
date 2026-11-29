import 'package:commandvibe/core/ui/status_message.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_core/testing.dart';
import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/realtime/live_loader.dart';

Widget _app(Widget child, {double textScale = 1}) => MaterialApp(
  locale: const Locale('uk'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: MediaQuery(
    data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
    child: Scaffold(body: child),
  ),
);

void main() {
  group('LoadFailedMessage', () {
    testWidgets('should explain the failure and retry on tap', (tester) async {
      var retries = 0;
      await tester.pumpWidget(
        _app(LoadFailedMessage(onRetry: () => retries++)),
      );

      expect(find.text('Не вдалося завантажити'), findsOneWidget);
      expect(find.textContaining('інтернет'), findsOneWidget);
      await tester.tap(find.text('Спробувати ще раз'));
      expect(retries, 1);
    });

    testWidgets('should fit a phone at 200% text', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(LoadFailedMessage(onRetry: () {}), textScale: 2),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('StatusMessage', () {
    testWidgets('should show the action only when one is given', (
      tester,
    ) async {
      var pressed = false;
      await tester.pumpWidget(
        _app(
          StatusMessage(
            icon: Icons.photo,
            title: 'Title',
            body: 'Body',
            actionLabel: 'Go',
            onAction: () => pressed = true,
          ),
        ),
      );
      await tester.tap(find.text('Go'));
      expect(pressed, isTrue);

      await tester.pumpWidget(
        _app(const StatusMessage(icon: Icons.photo, title: 'Title')),
      );
      expect(find.byType(FilledButton), findsNothing);
    });
  });

  group('LoaderStatus', () {
    testWidgets(
      'should turn the spinner into a retry once the first load fails',
      (tester) async {
        var calls = 0;
        final loader = LiveLoader<int>(
          FakeRealtimeClient(),
          topic: 'group:g1',
          reloadOn: const {},
          load: () async {
            calls++;
            throw NetworkException('offline');
          },
        );
        addTearDown(loader.dispose);
        await tester.pumpWidget(_app(LoaderStatus(loader: loader)));
        expect(find.byType(CircularProgressIndicator), findsOneWidget);

        await loader.reload();
        await tester.pump();
        expect(find.text('Не вдалося завантажити'), findsOneWidget);

        await tester.tap(find.text('Спробувати ще раз'));
        await tester.pump();
        expect(calls, 2);
      },
    );
  });
}
