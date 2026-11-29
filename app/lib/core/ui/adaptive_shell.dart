import 'package:commandvibe/core/ui/window_size.dart';
import 'package:flutter/material.dart';

class ShellTab {
  const ShellTab({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

/// Bottom navigation on a phone, a side rail from a tablet up, labelled on a desktop.
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({
    super.key,
    required this.currentIndex,
    required this.onSelected,
    required this.tabs,
    required this.child,
    this.badges = const {},
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;
  final List<ShellTab> tabs;
  final Widget child;

  /// Indexes of tabs that show a dot because something new is waiting there.
  final Set<int> badges;

  Widget _icon(int index) => Badge(
    isLabelVisible: badges.contains(index),
    smallSize: 8,
    child: Icon(tabs[index].icon),
  );

  @override
  Widget build(BuildContext context) =>
      WindowSizeBuilder(builder: (context, size) => _layout(size));

  Widget _layout(WindowSize size) {
    if (size != WindowSize.compact) {
      final extended = size == WindowSize.expanded;
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              // A phone on its side is this wide but short; large text must still reach every tab.
              scrollable: true,
              selectedIndex: currentIndex,
              onDestinationSelected: onSelected,
              extended: extended,
              labelType: extended
                  ? NavigationRailLabelType.none
                  : NavigationRailLabelType.all,
              destinations: [
                for (var i = 0; i < tabs.length; i++)
                  NavigationRailDestination(
                    icon: _icon(i),
                    label: Text(tabs[i].label),
                  ),
              ],
            ),
            Expanded(child: child),
          ],
        ),
      );
    }
    return Scaffold(
      body: child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: currentIndex,
        onDestinationSelected: onSelected,
        destinations: [
          for (var i = 0; i < tabs.length; i++)
            NavigationDestination(icon: _icon(i), label: tabs[i].label),
        ],
      ),
    );
  }
}
