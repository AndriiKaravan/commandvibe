import 'dart:math' as math;

import 'package:commandvibe/core/design/app_banner.dart';
import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/core/design/app_chip.dart';
import 'package:commandvibe/core/design/app_table.dart';
import 'package:commandvibe/core/design/empty_state.dart';
import 'package:commandvibe/core/design/list_row.dart';
import 'package:commandvibe/core/design/step_strip.dart';
import 'package:commandvibe/core/design/tab_strip.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/core/theme/glass_tokens.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// Where the design is looked at: a phone, a tablet, a laptop and a large monitor.
const _screens = {
  'a phone': Size(375, 800),
  'a tablet': Size(1024, 768),
  'a laptop': Size(1440, 900),
  'a monitor': Size(1920, 1080),
};

Widget _host(Widget child, {Brightness brightness = Brightness.light}) =>
    MaterialApp(
      locale: const Locale('uk'),
      theme: brightness == Brightness.light
          ? AppTheme.light(blur: false)
          : AppTheme.dark(blur: false),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

Future<void> _resize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  group('design tokens', () {
    test('should switch layouts at 768 and 1280 as the spec says', () {
      expect(AppBreakpoints.tablet, 768);
      expect(AppBreakpoints.desktop, 1280);
      expect(AppBreakpoints.layoutFor(375), AppLayout.mobile);
      expect(AppBreakpoints.layoutFor(767), AppLayout.mobile);
      expect(AppBreakpoints.layoutFor(768), AppLayout.tablet);
      expect(AppBreakpoints.layoutFor(1279), AppLayout.tablet);
      expect(AppBreakpoints.layoutFor(1280), AppLayout.desktop);
      expect(AppBreakpoints.layoutFor(1920), AppLayout.desktop);
    });

    test('should size the shell as the spec says', () {
      expect(AppSizes.railWide, 240);
      expect(AppSizes.railCompact, 72);
      expect(AppSizes.topBar, 64);
      expect(AppSizes.touchTarget, greaterThanOrEqualTo(48));
    });

    for (final (name, theme) in [
      ('light', AppTheme.light()),
      ('dark', AppTheme.dark()),
    ]) {
      test('should follow the spec colours in the $name theme', () {
        final glass = theme.extension<GlassTokens>()!;
        expect(
          glass.background,
          name == 'light' ? const Color(0xFFF4F6FA) : const Color(0xFF0E121D),
        );
        expect(
          glass.primaryButton,
          name == 'light' ? const Color(0xFF131B2E) : isNot(Colors.black),
        );
        expect(glass.blurSigma, 16);
      });

      test(
        'should keep text on cards and status colours readable in $name',
        () {
          final glass = theme.extension<GlassTokens>()!;
          for (final text in [
            glass.textSecondary,
            glass.accent,
            glass.success,
            glass.warning,
          ]) {
            expect(
              _contrast(text, glass.background),
              greaterThanOrEqualTo(4.5),
              reason: '$text on the $name background',
            );
          }
          expect(
            _contrast(glass.onAccent, glass.accentFill),
            greaterThanOrEqualTo(4.5),
          );
        },
      );
    }
  });

  group('design components', () {
    for (final MapEntry(key: name, value: size) in _screens.entries) {
      group('on $name', () {
        testWidgets('should lay a card with its title and action out', (
          tester,
        ) async {
          await _resize(tester, size);
          await tester.pumpWidget(
            _host(
              AppCard(
                title: 'Рейтинг команди',
                trailing: AppButton.tertiary(
                  label: 'Весь рейтинг',
                  onPressed: () {},
                ),
                child: const Text('Зміст'),
              ),
            ),
          );

          expect(find.text('Рейтинг команди'), findsOneWidget);
          expect(find.text('Весь рейтинг'), findsOneWidget);
          expect(tester.takeException(), isNull);
          final card = tester.getRect(find.byType(AppCard));
          expect(card.right, lessThanOrEqualTo(size.width));
        });

        testWidgets('should keep every button of a wrapped row on the screen', (
          tester,
        ) async {
          await _resize(tester, size);
          await tester.pumpWidget(
            _host(
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                // Two answers side by side wrap under each other when the screen is narrow.
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    AppButton.secondary(
                      key: const Key('no'),
                      label: 'Ні, дякую',
                      onPressed: () {},
                    ),
                    AppButton.primary(
                      key: const Key('yes'),
                      label: 'Допомогти',
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          );

          for (final key in ['no', 'yes']) {
            final rect = tester.getRect(find.byKey(Key(key)));
            expect(rect.right, lessThanOrEqualTo(size.width));
            expect(rect.height, greaterThanOrEqualTo(AppSizes.touchTarget));
          }
          expect(tester.takeException(), isNull);
        });

        testWidgets('should fill the width only when asked to', (tester) async {
          await _resize(tester, size);
          await tester.pumpWidget(
            _host(
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppButton.primary(
                      key: const Key('narrow'),
                      label: 'Далі',
                      onPressed: () {},
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppButton.primary(
                      key: const Key('wide'),
                      label: 'Далі',
                      expand: true,
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          );

          expect(
            tester.getSize(find.byKey(const Key('narrow'))).width,
            lessThan(size.width / 2),
          );
          expect(
            tester.getSize(find.byKey(const Key('wide'))).width,
            greaterThan(size.width - 2 * AppSpacing.md - 1),
          );
        });

        testWidgets('should wrap filter chips instead of overflowing', (
          tester,
        ) async {
          await _resize(tester, size);
          await tester.pumpWidget(
            _host(
              Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    for (final label in [
                      'Усі',
                      'Найпопулярніші',
                      'Мої',
                      'День',
                    ])
                      AppChip(
                        label: label,
                        selected: label == 'Усі',
                        onSelected: (_) {},
                      ),
                  ],
                ),
              ),
            ),
          );

          expect(tester.takeException(), isNull);
          expect(find.byType(AppChip), findsNWidgets(4));
        });

        testWidgets('should show a list row with a tap target', (tester) async {
          await _resize(tester, size);
          var taps = 0;
          await tester.pumpWidget(
            _host(
              AppListRow(
                leading: const CircleAvatar(child: Text('І')),
                title: 'Ірина',
                subtitle: 'День 5 · 5 фото',
                trailing: const Text('152 бали'),
                onTap: () => taps++,
              ),
            ),
          );

          await tester.tap(find.text('Ірина'));
          expect(taps, 1);
          expect(
            tester.getSize(find.byType(AppListRow)).height,
            greaterThanOrEqualTo(AppSizes.touchTarget),
          );
        });

        testWidgets(
          'should keep a table readable, dropping side columns on a phone',
          (tester) async {
            await _resize(tester, size);
            await tester.pumpWidget(
              _host(
                AppTable(
                  columns: const [
                    AppTableColumn(label: 'Місце', width: 56),
                    AppTableColumn(label: 'Команда', flex: 3),
                    AppTableColumn(label: 'Бали', alignEnd: true, width: 80),
                    AppTableColumn(
                      label: 'Серія',
                      alignEnd: true,
                      width: 80,
                      hideOnMobile: true,
                    ),
                  ],
                  rows: const [
                    [Text('1'), Text('Ірина'), Text('152'), Text('5')],
                    [Text('2'), Text('Тарас'), Text('139'), Text('3')],
                  ],
                  highlightedRow: 1,
                ),
              ),
            );

            expect(tester.takeException(), isNull);
            expect(find.text('Команда'), findsOneWidget);
            expect(
              find.text('Серія'),
              size.width < AppBreakpoints.tablet
                  ? findsNothing
                  : findsOneWidget,
            );
          },
        );

        testWidgets('should say nothing is here yet and offer a way on', (
          tester,
        ) async {
          await _resize(tester, size);
          var tapped = false;
          await tester.pumpWidget(
            _host(
              AppEmptyState(
                icon: Icons.photo_library_outlined,
                title: 'Тут ще порожньо',
                message: 'Фото з\'являться, коли хтось виконає завдання.',
                actionLabel: 'До завдання',
                onAction: () => tapped = true,
              ),
            ),
          );

          await tester.tap(find.text('До завдання'));
          expect(tapped, isTrue);
          expect(tester.takeException(), isNull);
        });

        testWidgets('should show a banner with both of its answers', (
          tester,
        ) async {
          await _resize(tester, size);
          await tester.pumpWidget(
            _host(
              AppBanner(
                message:
                    'Допоможи покращити гру? Ми збираємо лише безіменну статистику.',
                actions: [
                  AppButton.secondary(label: 'Ні, дякую', onPressed: () {}),
                  AppButton.primary(label: 'Допомогти', onPressed: () {}),
                ],
              ),
            ),
          );

          for (final label in ['Ні, дякую', 'Допомогти']) {
            final rect = tester.getRect(find.text(label));
            expect(rect.right, lessThanOrEqualTo(size.width));
          }
          expect(tester.takeException(), isNull);
        });

        testWidgets('should lay the three setup steps out and mark progress', (
          tester,
        ) async {
          await _resize(tester, size);
          await tester.pumpWidget(
            _host(
              const StepStrip(
                steps: [
                  StepItem(
                    title: '1. Запросіть команду',
                    caption: '12 учасників',
                    icon: Icons.group_outlined,
                    state: StepProgress.done,
                  ),
                  StepItem(
                    title: '2. Налаштуйте календар',
                    caption: '14 днів',
                    icon: Icons.calendar_month_outlined,
                    state: StepProgress.current,
                  ),
                  StepItem(
                    title: '3. Додайте призи',
                    caption: '3 призи',
                    icon: Icons.emoji_events_outlined,
                    state: StepProgress.todo,
                  ),
                ],
              ),
            ),
          );

          expect(find.text('2. Налаштуйте календар'), findsOneWidget);
          expect(tester.takeException(), isNull);
        });

        testWidgets('should switch tabs of a strip', (tester) async {
          await _resize(tester, size);
          var index = 0;
          await tester.pumpWidget(
            _host(
              StatefulBuilder(
                builder: (context, setState) => AppTabStrip(
                  labels: const [
                    'Огляд та запрошення',
                    'Налаштування гри',
                    'Учасники та посилання',
                    'Таємний Санта',
                    'Звіти та модерація',
                  ],
                  index: index,
                  onChanged: (value) => setState(() => index = value),
                ),
              ),
            ),
          );

          // On a phone the strip scrolls sideways; the tab is reached by scrolling to it.
          await tester.ensureVisible(find.text('Налаштування гри'));
          await tester.pump();
          await tester.tap(find.text('Налаштування гри'));
          await tester.pump();
          expect(index, 1);
          expect(tester.takeException(), isNull);
        });
      });
    }

    testWidgets('should paint the same components in the dark theme', (
      tester,
    ) async {
      await _resize(tester, _screens['a laptop']!);
      await tester.pumpWidget(
        _host(
          AppCard(
            title: 'Призи',
            child: AppButton.primary(label: 'Додати', onPressed: () {}),
          ),
          brightness: Brightness.dark,
        ),
      );

      expect(find.text('Призи'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
