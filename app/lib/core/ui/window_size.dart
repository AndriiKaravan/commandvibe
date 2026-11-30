import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/ui/shell_chrome.dart';
import 'package:flutter/widgets.dart';

/// Material 3 window width classes; the one place that knows the breakpoints.
enum WindowSize {
  /// Phones: bottom bar, one column.
  compact,

  /// Tablets upright, small windows: side rail, one capped column.
  medium,

  /// Desktops, tablets in landscape: labelled rail, two panes where they help.
  expanded;

  static WindowSize forWidth(double width) =>
      switch (AppBreakpoints.layoutFor(width)) {
        AppLayout.mobile => compact,
        AppLayout.tablet => medium,
        AppLayout.desktop => expanded,
      };

  /// The size class of the space the caller is laid out in.
  static WindowSize of(BoxConstraints constraints) =>
      forWidth(constraints.maxWidth);
}

/// The widest a single column of content gets, so lines stay readable.
const singleColumnMaxWidth = 720.0;

/// The widest two panes get together on a large screen.
const twoPaneMaxWidth = 1280.0;

/// Builds for the size class of the window: the one the shell reports when there is a shell, since the
/// rail takes 240 px that must not turn a desktop into a tablet; otherwise that of the width available.
class WindowSizeBuilder extends StatelessWidget {
  const WindowSizeBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, WindowSize size) builder;

  @override
  Widget build(BuildContext context) {
    final inShell = ShellChrome.layoutOf(context);
    if (inShell != null) {
      return builder(context, switch (inShell) {
        AppLayout.mobile => WindowSize.compact,
        AppLayout.tablet => WindowSize.medium,
        AppLayout.desktop => WindowSize.expanded,
      });
    }
    return LayoutBuilder(
      builder: (context, constraints) =>
          builder(context, WindowSize.of(constraints)),
    );
  }
}
