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
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Every component of the design system on one page, for golden images and for the eye.
/// Texts are the app's real Ukrainian wording; it lives in the tests, not in the shipped app.
class DesignGallery extends StatelessWidget {
  const DesignGallery({super.key});

  /// The gallery inside the app theme, as a whole app.
  static Widget app({required Brightness brightness}) => MaterialApp(
    debugShowCheckedModeBanner: false,
    locale: const Locale('uk'),
    theme: _withFont(
      brightness == Brightness.light
          ? AppTheme.light(blur: false)
          : AppTheme.dark(blur: false),
    ),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => GlassBackground(child: child!),
    home: const Scaffold(
      backgroundColor: Colors.transparent,
      body: DesignGallery(),
    ),
  );

  /// The tests load Roboto, but the theme names no family, so the images would fall back to blocks.
  static ThemeData _withFont(ThemeData theme) =>
      theme.copyWith(textTheme: theme.textTheme.apply(fontFamily: 'Roboto'));

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.all(AppSpacing.lg),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.md,
          children: [
            const StepStrip(
              steps: [
                StepItem(
                  title: '1. Запроси команду',
                  caption: '12 учасників',
                  icon: Icons.group_outlined,
                  state: StepProgress.done,
                ),
                StepItem(
                  title: '2. Налаштуй календар',
                  caption: '14 днів, 5-й день триває',
                  icon: Icons.calendar_month_outlined,
                  state: StepProgress.current,
                ),
                StepItem(
                  title: '3. Додай призи',
                  caption: '3 призи додано',
                  icon: Icons.emoji_events_outlined,
                  state: StepProgress.todo,
                ),
              ],
            ),
            AppTabStrip(
              labels: const [
                'Огляд та запрошення',
                'Налаштування гри',
                'Учасники та посилання',
                'Таємний Санта',
                'Звіти та модерація',
              ],
              index: 0,
              onChanged: (_) {},
            ),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppChip(label: 'Усі', selected: true, onSelected: (_) {}),
                AppChip(
                  label: 'Найпопулярніші',
                  selected: false,
                  onSelected: (_) {},
                ),
                AppChip(label: 'Мої', selected: false, onSelected: (_) {}),
                AppChip(
                  label: 'День',
                  icon: Icons.calendar_today_outlined,
                  selected: false,
                  onSelected: (_) {},
                ),
              ],
            ),
            AppCard(
              title: 'Рейтинг команди',
              trailing: AppButton.tertiary(
                label: 'Весь рейтинг',
                icon: Icons.arrow_forward,
                onPressed: () {},
              ),
              child: AppTable(
                columns: const [
                  AppTableColumn(label: 'Місце', width: 64),
                  AppTableColumn(label: 'Команда', flex: 3),
                  AppTableColumn(label: 'Серія', width: 90, hideOnMobile: true),
                  AppTableColumn(label: 'Бали', width: 80, alignEnd: true),
                ],
                rows: const [
                  [Text('1'), Text('Ірина'), Text('5 днів'), Text('152')],
                  [Text('2'), Text('Тарас'), Text('3 дні'), Text('139')],
                  [Text('3'), Text('Ви (Андрій)'), Text('4 дні'), Text('128')],
                ],
                highlightedRow: 2,
              ),
            ),
            AppCard(
              title: 'Учасники',
              subtitle: '12 учасників',
              child: Column(
                children: [
                  AppListRow(
                    leading: const CircleAvatar(child: Text('І')),
                    title: 'Ірина',
                    subtitle: '5 фото',
                    trailing: const Text('152 бали'),
                    onTap: () {},
                  ),
                  AppListRow(
                    leading: const CircleAvatar(child: Text('А')),
                    title: 'Андрій',
                    subtitle: '4 фото',
                    trailing: const Text('128 балів'),
                    selected: true,
                    onTap: () {},
                  ),
                ],
              ),
            ),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                AppButton.primary(
                  label: 'Завантажити фото',
                  icon: Icons.photo_camera_outlined,
                  onPressed: () {},
                ),
                AppButton.secondary(
                  label: 'Нагадати тим, хто не здав',
                  onPressed: () {},
                ),
                AppButton.tertiary(label: 'Пропустити', onPressed: () {}),
                const AppButton.primary(label: 'Недоступно', onPressed: null),
              ],
            ),
            AppBanner(
              message:
                  'Допоможи покращити гру? Ми збираємо лише безіменну статистику дій — без імен, текстів і фото.',
              actions: [
                AppButton.secondary(label: 'Ні, дякую', onPressed: () {}),
                AppButton.primary(label: 'Допомогти', onPressed: () {}),
              ],
            ),
            AppBanner(
              tone: AppBannerTone.warning,
              message: 'Групу буде видалено через 3 дні.',
              actions: [
                AppButton.secondary(label: 'Скасувати', onPressed: () {}),
              ],
            ),
            AppEmptyState(
              icon: Icons.photo_library_outlined,
              title: 'Тут ще порожньо',
              message: "Фото з'являться, коли хтось виконає завдання.",
              actionLabel: 'До завдання',
              onAction: () {},
            ),
          ],
        ),
      ),
    ),
  );
}
