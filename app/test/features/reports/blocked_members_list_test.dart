import 'package:commandvibe/features/reports/ui/blocked_members_list.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('uk'),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  group('BlockedMembersList', () {
    testWidgets('should list blocked members and unblock one', (tester) async {
      final blocked = [(id: 'b1', name: 'Petro'), (id: 'b2', name: 'Olena')];
      final unblocked = <String>[];
      await tester.pumpWidget(
        _app(
          BlockedMembersList(
            load: () async => List.of(blocked),
            unblock: (id) async {
              unblocked.add(id);
              blocked.removeWhere((member) => member.id == id);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Petro'), findsOneWidget);
      expect(find.text('Olena'), findsOneWidget);
      await tester.tap(find.byKey(const Key('unblock-b1')));
      await tester.pumpAndSettle();

      expect(unblocked, ['b1']);
      expect(find.text('Petro'), findsNothing);
      expect(find.text('Olena'), findsOneWidget);
    });

    testWidgets('should say when nobody is blocked', (tester) async {
      await tester.pumpWidget(
        _app(
          BlockedMembersList(load: () async => const [], unblock: (_) async {}),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ти нікого не блокував'), findsOneWidget);
    });
  });
}
