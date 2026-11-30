import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/ui/adaptive_shell.dart';
import 'package:flutter/material.dart';

/// The side rail: 240 px with labels on a desktop, 72 px with icons and tooltips on a tablet.
///
/// [header] sits above the tabs (the brand, a group switcher) and [footer] under them (the person).
class ShellRail extends StatelessWidget {
  const ShellRail({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onSelected,
    required this.extended,
    this.badges = const {},
    this.header,
    this.footer,
  });

  final List<ShellTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  /// Labelled and wide (a desktop), or icons only (a tablet).
  final bool extended;
  final Set<int> badges;
  final Widget? header;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    return SizedBox(
      width: extended ? AppSizes.railWide : AppSizes.railCompact,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: glass.fill,
          border: Border(right: BorderSide(color: glass.border)),
        ),
        child: SafeArea(
          right: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ?header,
              Expanded(
                // A phone on its side can be this wide yet short: the tabs scroll rather than clip.
                child: ListView(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  children: [
                    for (var i = 0; i < tabs.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: _RailItem(
                          tab: tabs[i],
                          selected: i == currentIndex,
                          extended: extended,
                          dot: badges.contains(i),
                          onTap: () => onSelected(i),
                        ),
                      ),
                  ],
                ),
              ),
              ?footer,
            ],
          ),
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.tab,
    required this.selected,
    required this.extended,
    required this.dot,
    required this.onTap,
  });

  final ShellTab tab;
  final bool selected;
  final bool extended;
  final bool dot;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final color = selected
        ? glass.onAccent
        : Theme.of(context).colorScheme.onSurface;
    final icon = Badge(
      isLabelVisible: dot,
      smallSize: 8,
      child: Icon(tab.icon, color: color),
    );
    final item = Semantics(
      button: true,
      selected: selected,
      label: tab.wideLabel ?? tab.label,
      // The children are hidden from the reader, so the tap action must be offered here.
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? glass.accentFill : Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                mainAxisAlignment: extended
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  icon,
                  if (extended) ...[
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Text(
                        tab.wideLabel ?? tab.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: color,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return extended
        ? item
        : Tooltip(
            message: tab.wideLabel ?? tab.label,
            // The semantics above already carry the name.
            excludeFromSemantics: true,
            child: item,
          );
  }
}
