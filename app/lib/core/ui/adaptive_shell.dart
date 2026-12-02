import 'package:commandvibe/core/analytics/consent_banner.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/ui/shell_chrome.dart';
import 'package:commandvibe/core/ui/shell_rail.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:flutter/material.dart';

class ShellTab {
  const ShellTab({required this.label, required this.icon, this.wideLabel});

  /// The short name, for the bottom bar of a phone.
  final String label;
  final IconData icon;

  /// A fuller name for the side rail, where there is room: "My profile" beside the phone's "Me".
  final String? wideLabel;
}

/// Bottom navigation on a phone; from a tablet up a side rail (icons on a tablet, labelled on a
/// desktop) with a [topBar] over the content.
class AdaptiveShell extends StatelessWidget {
  const AdaptiveShell({
    super.key,
    required this.currentIndex,
    required this.onSelected,
    required this.tabs,
    required this.child,
    this.badges = const {},
    this.topBar,
    this.railHeader,
    this.railFooter,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;
  final List<ShellTab> tabs;
  final Widget child;

  /// Indexes of tabs that show a dot because something new is waiting there.
  final Set<int> badges;

  /// Over the content from a tablet up; a phone shows none and its pages keep their own title bars.
  final Widget? topBar;

  /// Above the tabs in the rail: the brand, a group switcher.
  final Widget? railHeader;

  /// Under the tabs in the rail: the person.
  final Widget? railFooter;

  @override
  Widget build(BuildContext context) => WindowSizeBuilder(builder: _layout);

  Widget _layout(BuildContext context, WindowSize size) {
    if (size == WindowSize.compact) {
      return ShellChrome(
        hasTopBar: false,
        layout: AppLayout.mobile,
        child: Scaffold(
          body: child,
          // Six tabs share one row: a larger system font is capped here so a label never breaks in a word.
          bottomNavigationBar: MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.15,
            child: NavigationBar(
              selectedIndex: currentIndex,
              onDestinationSelected: onSelected,
              destinations: [
                for (var i = 0; i < tabs.length; i++)
                  NavigationDestination(icon: _icon(i), label: tabs[i].label),
              ],
            ),
          ),
        ),
      );
    }
    return ShellChrome(
      hasTopBar: topBar != null,
      layout: size == WindowSize.expanded
          ? AppLayout.desktop
          : AppLayout.tablet,
      child: Scaffold(
        body: Row(
          children: [
            ShellRail(
              tabs: tabs,
              currentIndex: currentIndex,
              onSelected: onSelected,
              extended: size == WindowSize.expanded,
              badges: badges,
              header: railHeader,
              footer: railFooter,
            ),
            Expanded(
              child: ConsentClaim(
                child: Column(
                  children: [
                    // The bar sits under the status bar, and the page below it must not pad for it twice.
                    if (topBar != null)
                      SafeArea(bottom: false, left: false, child: topBar!),
                    Expanded(
                      child: topBar == null
                          ? child
                          : MediaQuery.removePadding(
                              context: context,
                              removeTop: true,
                              child: child,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _icon(int index) => Badge(
    isLabelVisible: badges.contains(index),
    smallSize: 8,
    child: Icon(tabs[index].icon),
  );
}
