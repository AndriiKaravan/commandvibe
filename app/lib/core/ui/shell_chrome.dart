import 'package:commandvibe/core/design/tokens.dart';
import 'package:flutter/widgets.dart';

/// Tells the pages inside the shell what frame the shell already draws around them.
///
/// With a top bar the shell carries the group name and the bell, so a page leaves its own title bar out
/// and shows its title as a heading instead; on a phone the page keeps its own bar.
class ShellChrome extends InheritedWidget {
  const ShellChrome({
    super.key,
    required this.hasTopBar,
    required this.layout,
    required super.child,
  });

  final bool hasTopBar;

  /// The layout of the whole window, which the pages inside follow rather than the width left beside the rail.
  final AppLayout layout;

  /// Whether the shell around [context] draws a top bar; false outside any shell.
  static bool hasTopBarOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellChrome>()?.hasTopBar ??
      false;

  /// The layout of the window around [context]; null outside a shell.
  static AppLayout? layoutOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShellChrome>()?.layout;

  @override
  bool updateShouldNotify(ShellChrome oldWidget) =>
      hasTopBar != oldWidget.hasTopBar || layout != oldWidget.layout;
}
