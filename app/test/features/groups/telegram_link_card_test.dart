import 'package:commandvibe/core/platform/link_opener.dart';
import 'package:commandvibe/features/groups/ui/telegram_link_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_app.dart';

class _Opener implements LinkOpener {
  final opened = <Uri>[];

  @override
  Future<bool> open(Uri uri) async {
    opened.add(uri);
    return true;
  }
}

void main() {
  group('TelegramLinkCard', () {
    late _Opener opener;
    final copied = <String>[];

    Future<void> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 2000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      opener = _Opener();
      final services = await fakeServices(
        FakeBackend({
          'POST /groups/g1/telegram/link-code': (_) => {
            'code': 'g1-abcd2345',
            'expiresAt': '2026-12-02T10:15:00.000Z',
          },
        }),
        organizer: true,
      );
      await tester.pumpWidget(
        servicesApp(
          services,
          fakeGroupLive(services),
          SingleChildScrollView(
            child: TelegramLinkCard(groupId: 'g1', opener: opener),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    setUp(() {
      copied.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copied.add((call.arguments as Map)['text'] as String);
            }
            return null;
          });
    });

    testWidgets('should list the three steps and name the bot', (tester) async {
      await pump(tester);

      expect(find.textContaining('1. Відкрий чат своєї групи'), findsOneWidget);
      expect(find.textContaining('@CommandVibe_bot'), findsNWidgets(2));
      expect(find.textContaining('2. У чаті групи надішли'), findsOneWidget);
      expect(find.textContaining('3. Бот відповість'), findsOneWidget);
    });

    testWidgets('should keep the command in one piece when the line breaks', (
      tester,
    ) async {
      await pump(tester);

      // The slash may not part from the word, nor the word from the code.
      expect(find.textContaining('/\u2060connect\u00A0КОД'), findsOneWidget);
    });

    testWidgets('should open the bot from the button', (tester) async {
      await pump(tester);

      await tester.tap(find.byKey(const Key('telegram-open-bot')));
      await tester.pump();

      expect(opener.opened, [Uri.parse('https://t.me/CommandVibe_bot')]);
    });

    testWidgets('should copy the command with the code in it', (tester) async {
      await pump(tester);
      expect(find.byKey(const Key('telegram-copy')), findsNothing);

      await tester.tap(find.byKey(const Key('telegram-code')));
      await tester.pumpAndSettle();
      expect(find.text('/connect g1-abcd2345'), findsOneWidget);
      await tester.tap(find.byKey(const Key('telegram-copy')));
      await tester.pump();

      expect(copied, ['/connect g1-abcd2345']);
    });
  });
}
