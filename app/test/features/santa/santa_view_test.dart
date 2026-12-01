import 'package:commandvibe/features/santa/data/santa_models.dart';
import 'package:commandvibe/features/santa/data/santa_repository.dart';
import 'package:commandvibe/features/santa/ui/santa_view.dart';
import 'package:commandvibe/features/santa/ui/santa_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ks_core/testing.dart';

class _Santa implements SantaRepository {
  _Santa(this.state);

  SantaState state;
  final joined = <String>[];

  @override
  Future<SantaState> load(String groupId) async => state;

  @override
  Future<SantaState> configure(
    String groupId, {
    required DateTime drawAt,
    String? budget,
    String? exchangeDate,
  }) async => state;

  @override
  Future<void> disable(String groupId) async {}

  @override
  Future<SantaState> join(String groupId, String wishlist) async {
    joined.add(wishlist);
    return state;
  }

  @override
  Future<void> leave(String groupId) async {}

  @override
  Future<SantaState> draw(String groupId) async => state;

  @override
  Future<void> hint(String groupId, String text) async {}
}

final _open = SantaState(
  enabled: true,
  drawAt: DateTime.utc(2026, 12, 10, 8),
  budget: 'до 500 грн',
  exchangeDate: '2026-12-24',
  participants: 2,
);

final _drawn = SantaState(
  enabled: true,
  drawAt: DateTime.utc(2026, 12, 10, 8),
  drawnAt: DateTime(2026, 12, 2, 19, 13),
  drawn: true,
  participants: 4,
  myWishlist: 'книжки',
  assignment: const SantaAssignment(
    memberId: 'm2',
    displayName: 'Ігор',
    wishlist: 'зелений чай',
    hintsSent: [],
  ),
  hintsReceived: const ['Я поруч щодня'],
);

void main() {
  group('SantaBody', () {
    Future<_Santa> pump(
      WidgetTester tester,
      SantaState state, {
      Size size = const Size(390, 844),
      bool isOwner = false,
    }) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repository = _Santa(state);
      final viewModel = SantaViewModel(
        repository,
        FakeRealtimeClient(),
        groupId: 'g1',
      )..start();
      addTearDown(viewModel.dispose);
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('uk'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: viewModel,
              builder: (context, _) =>
                  SantaBody(viewModel: viewModel, isOwner: isOwner),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return repository;
    }

    testWidgets('should let a member sign up with a wishlist', (tester) async {
      final repository = await pump(tester, _open);

      await tester.tap(find.byKey(const Key('santa-join')));
      await tester.pumpAndSettle();
      expect(find.text('Заповни це поле'), findsOneWidget);
      expect(repository.joined, isEmpty);

      await tester.enterText(find.byKey(const Key('santa-wishlist')), 'чай');
      await tester.tap(find.byKey(const Key('santa-join')));
      await tester.pumpAndSettle();
      expect(repository.joined, ['чай']);
    });

    testWidgets('should show the giver who they give to and their hints', (
      tester,
    ) async {
      await pump(tester, _drawn);

      expect(find.text('Ти даруєш: Ігор'), findsOneWidget);
      expect(find.text('Вішлист: зелений чай'), findsOneWidget);
      expect(find.byKey(const Key('santa-hint')), findsOneWidget);
      expect(find.text('• Я поруч щодня'), findsOneWidget);
      expect(find.byKey(const Key('santa-join')), findsNothing);
    });

    testWidgets('should say the draw has been held, not when it was planned', (
      tester,
    ) async {
      await pump(tester, _drawn);

      expect(find.textContaining('Жеребкування проведено'), findsOneWidget);
      expect(find.textContaining('2 грудня'), findsOneWidget);
      expect(find.textContaining('Жеребкування: '), findsNothing);
    });

    testWidgets('should say the draw has been held even without its time', (
      tester,
    ) async {
      await pump(
        tester,
        SantaState(
          enabled: true,
          drawAt: DateTime.utc(2026, 12, 10, 8),
          drawn: true,
          participants: 3,
        ),
      );

      expect(find.text('Жеребкування проведено'), findsOneWidget);
    });

    testWidgets('should give the organizer the list and the draw button', (
      tester,
    ) async {
      await pump(
        tester,
        SantaState(
          enabled: true,
          drawAt: DateTime.utc(2026, 12, 10, 8),
          participants: 3,
          names: const ['Олена', 'Ігор', 'Марта'],
        ),
        isOwner: true,
      );

      expect(find.text('• Марта'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('santa-draw')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('santa-draw')), findsOneWidget);
    });

    testWidgets(
      'should let an organizer start Santa in a group that has none',
      (tester) async {
        await pump(tester, const SantaState(enabled: false), isOwner: true);

        expect(
          find.textContaining('Тайний Санта: кожен, хто захоче'),
          findsOne,
        );
        expect(find.byKey(const Key('santa-save')), findsOneWidget);
      },
    );

    testWidgets('should only tell a member that Santa may still start', (
      tester,
    ) async {
      await pump(tester, const SantaState(enabled: false));

      expect(
        find.text(
          'Організатор ще може запустити Тайного Санту — тоді тут з\'явиться запис.',
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('santa-save')), findsNothing);
    });

    for (final size in const [Size(390, 844), Size(1440, 900)]) {
      testWidgets('should lay out at ${size.width.toInt()} without overflow', (
        tester,
      ) async {
        await pump(tester, _drawn, size: size);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
