import 'package:commandvibe/features/jokers/ui/jokers_card.dart';
import 'package:commandvibe/features/today/ui/today_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fake_app.dart';

// The tab is one ListView: a card that scrolls out of it is disposed, so its state must survive that.
void main() {
  group('Today tab cards', () {
    testWidgets('should not reload when scrolled away and back', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final backend = FakeBackend({});
      final services = await fakeServices(backend);
      final live = fakeGroupLive(services);
      await tester.pumpWidget(
        servicesApp(
          services,
          live,
          ListView(
            key: const Key('list'),
            children: const [
              TodayCard(groupId: 'g1'),
              JokersCard(groupId: 'g1'),
              SizedBox(height: 3000),
            ],
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      int count(String call) => backend.calls.where((c) => c == call).length;
      Map<String, int> reads() => {
        'today': count('GET /groups/g1/today'),
        'jokers': count('GET /groups/g1/me/jokers'),
      };
      final before = reads();
      expect(before['today'], greaterThan(0));

      await tester.drag(find.byKey(const Key('list')), const Offset(0, -2500));
      await tester.pump();
      await tester.drag(find.byKey(const Key('list')), const Offset(0, 2500));
      await tester.pump();
      await tester.pump();

      expect(reads(), before);
    });
  });
}
