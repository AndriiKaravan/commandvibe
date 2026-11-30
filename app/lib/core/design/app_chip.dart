import 'package:commandvibe/core/design/tokens.dart';
import 'package:flutter/material.dart';

/// A filter or choice chip; the selected one is filled with the brand colour.
class AppChip extends StatelessWidget {
  const AppChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final color = selected
        ? glass.onAccent
        : Theme.of(context).colorScheme.onSurface;
    return FilterChip(
      label: Text(label),
      avatar: icon == null ? null : Icon(icon, size: 18, color: color),
      selected: selected,
      showCheckmark: false,
      onSelected: onSelected,
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.w600),
      backgroundColor: Colors.transparent,
      selectedColor: glass.accentFill,
      side: BorderSide(color: selected ? glass.accentFill : glass.border),
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
    );
  }
}
