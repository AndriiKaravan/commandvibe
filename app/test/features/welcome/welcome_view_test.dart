import 'package:commandvibe/features/welcome/welcome_view.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('WelcomeView', () {
    Future<GoRouter> pump(WidgetTester tester, {required bool telegram}) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => WelcomeView(fromTelegram: telegram),
          ),
          GoRoute(
            path: '/join',
            builder: (context, state) =>
                Text('join ${state.uri.queryParameters['t']}'),
          ),
          GoRoute(
            path: '/org/login',
            builder: (context, state) => const Text('login'),
          ),
        ],
      );
      await tester.pumpWidget(
        MaterialApp.router(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
      await tester.pumpAndSettle();
      return router;
    }

    testWidgets(
      'should ask for the group link or code when opened from the bot menu',
      (tester) async {
        await pump(tester, telegram: true);

        expect(find.text('Відкрий посилання з групи'), findsOneWidget);
        expect(find.byKey(const Key('organizer-sign-in')), findsNothing);
      },
    );

    testWidgets('should accept a bare invite code', (tester) async {
      await pump(tester, telegram: true);

      await tester.enterText(
        find.byKey(const Key('invite-link')),
        'abcdefghijklmnop1234',
      );
      await tester.tap(find.byKey(const Key('open-invite')));
      await tester.pumpAndSettle();

      expect(find.text('join abcdefghijklmnop1234'), findsOneWidget);
    });

    testWidgets('should ask for a link when the field is empty', (
      tester,
    ) async {
      await pump(tester, telegram: false);

      await tester.enterText(find.byKey(const Key('invite-link')), '   ');
      await tester.tap(find.byKey(const Key('open-invite')));
      await tester.pumpAndSettle();

      expect(find.text('Заповни це поле'), findsOneWidget);
      expect(find.textContaining('join '), findsNothing);
    });

    testWidgets('should say a pasted text is not an invite', (tester) async {
      await pump(tester, telegram: false);

      await tester.enterText(find.byKey(const Key('invite-link')), 'hello');
      await tester.tap(find.byKey(const Key('open-invite')));
      await tester.pumpAndSettle();

      expect(
        find.text('Це не схоже на посилання чи код запрошення'),
        findsOneWidget,
      );
    });

    testWidgets('should keep the organizer sign-in outside Telegram', (
      tester,
    ) async {
      await pump(tester, telegram: false);

      expect(find.byKey(const Key('organizer-sign-in')), findsOneWidget);
    });
  });
}
