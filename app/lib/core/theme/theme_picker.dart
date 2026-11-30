import 'package:commandvibe/core/theme/app_theme_mode.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Light, dark or the system's, as three segments.
class ThemePicker extends StatelessWidget {
  const ThemePicker({super.key, required this.themeMode});

  final AppThemeMode themeMode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: themeMode,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(l10n.themeTitle, style: Theme.of(context).textTheme.titleSmall),
          SegmentedButton<ThemeMode>(
            key: const Key('app-theme'),
            segments: [
              ButtonSegment(
                value: ThemeMode.light,
                label: Text(l10n.themeLight),
              ),
              ButtonSegment(value: ThemeMode.dark, label: Text(l10n.themeDark)),
              ButtonSegment(
                value: ThemeMode.system,
                label: Text(l10n.themeSystem),
              ),
            ],
            selected: {themeMode.value},
            onSelectionChanged: (mode) => themeMode.choose(mode.first),
          ),
        ],
      ),
    );
  }
}

/// A small button for the rail's foot: the current theme's icon, a menu of the three.
class ThemeMenuButton extends StatelessWidget {
  const ThemeMenuButton({super.key, required this.themeMode});

  final AppThemeMode themeMode;

  static IconData iconOf(ThemeMode mode) => switch (mode) {
    ThemeMode.light => Icons.light_mode_outlined,
    ThemeMode.dark => Icons.dark_mode_outlined,
    ThemeMode.system => Icons.brightness_auto_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String label(ThemeMode mode) => switch (mode) {
      ThemeMode.light => l10n.themeLight,
      ThemeMode.dark => l10n.themeDark,
      ThemeMode.system => l10n.themeSystem,
    };
    return ListenableBuilder(
      listenable: themeMode,
      builder: (context, _) => PopupMenuButton<ThemeMode>(
        key: const Key('theme-menu'),
        tooltip: l10n.themeTitle,
        icon: Icon(iconOf(themeMode.value)),
        initialValue: themeMode.value,
        onSelected: themeMode.choose,
        itemBuilder: (context) => [
          for (final mode in ThemeMode.values)
            PopupMenuItem(
              value: mode,
              child: Row(
                spacing: 12,
                children: [Icon(iconOf(mode)), Text(label(mode))],
              ),
            ),
        ],
      ),
    );
  }
}
