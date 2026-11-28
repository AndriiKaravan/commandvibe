import 'package:flutter/widgets.dart';

/// Material 3 window width classes; the one place that knows the breakpoints.
enum WindowSize {
  /// Phones: bottom bar, one column.
  compact,

  /// Tablets upright, small windows: side rail, one capped column.
  medium,

  /// Desktops, tablets in landscape: labelled rail, two panes where they help.
  expanded;

  static WindowSize forWidth(double width) => width < 600
      ? compact
      : width < 1024
      ? medium
      : expanded;

  /// The size class of the space the caller is laid out in.
  static WindowSize of(BoxConstraints constraints) =>
      forWidth(constraints.maxWidth);
}

/// The widest a single column of content gets, so lines stay readable.
const singleColumnMaxWidth = 720.0;

/// The widest two panes get together on a large screen.
const twoPaneMaxWidth = 1280.0;

/// Builds for the size class of the available width, not of the whole screen.
class WindowSizeBuilder extends StatelessWidget {
  const WindowSizeBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, WindowSize size) builder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        builder(context, WindowSize.of(constraints)),
  );
}
