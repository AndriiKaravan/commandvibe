import 'package:commandvibe/core/design/tokens.dart';
import 'package:flutter/material.dart';

/// The name of a setting behind its icon on a tinted square.
class SettingTitle extends StatelessWidget {
  const SettingTitle({super.key, required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      spacing: AppSpacing.sm + 4,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Icon(icon, size: 20, color: scheme.onPrimaryContainer),
          ),
        ),
        Flexible(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
      ],
    );
  }
}
