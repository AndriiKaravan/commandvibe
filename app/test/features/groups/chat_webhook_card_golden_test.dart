import 'dart:io';

import 'package:commandvibe/features/groups/data/chat_webhook_repository.dart';
import 'package:commandvibe/features/groups/ui/chat_webhook_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/key_screens.dart';
import '../../support/test_fonts.dart';
import 'chat_webhook_card_test.dart' show FakeChatWebhookRepository;

/// The Slack/Teams card of the panel, before and after a link is set, in both themes.
void main() {
  group('ChatWebhookCard golden', skip: !Platform.isMacOS, () {
    var fontsLoaded = false;

    setUpAll(() async => fontsLoaded = await loadTestFonts());

    for (final brightness in Brightness.values) {
      for (final (name, state) in [
        ('empty', const ChatWebhookState()),
        (
          'connected',
          const ChatWebhookState(
            kind: WebhookKind.slack,
            hint: 'hooks.slack.com…/tXYZ',
          ),
        ),
      ]) {
        testWidgets('should look right: $name, ${brightness.name}', (
          tester,
        ) async {
          if (!fontsLoaded) {
            markTestSkipped('SDK fonts not found');
            return;
          }
          tester.view.physicalSize = const Size(400, 520);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            keyScreenApp(
              Padding(
                padding: const EdgeInsets.all(16),
                child: ChatWebhookCard(
                  groupId: 'g1',
                  repository: FakeChatWebhookRepository(state: state),
                ),
              ),
              brightness,
            ),
          );
          await tester.pumpAndSettle();
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/chat_webhook_${name}_${brightness.name}.png',
            ),
          );
        });
      }
    }
  });
}
