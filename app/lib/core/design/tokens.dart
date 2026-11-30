import 'package:commandvibe/core/theme/glass_tokens.dart';
import 'package:flutter/material.dart';

/// Gaps between things, on a 4-point grid.
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;
  static const double xxl = 48;
}

/// Corner radii: small controls, cards and big surfaces.
abstract final class AppRadius {
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
}

/// Sizes the page frame is built from.
abstract final class AppSizes {
  /// The left rail with labels, on a desktop.
  static const double railWide = 240;

  /// The left rail with icons only, on a tablet.
  static const double railCompact = 72;

  /// The top bar on a tablet and a desktop.
  static const double topBar = 64;

  /// The smallest thing a finger is asked to hit.
  static const double touchTarget = 48;

  /// The widest a page of content gets, so lines stay readable.
  static const double contentMaxWidth = 1280;
}

/// How the screen is laid out: one column with a bottom bar, an icon rail, or a labelled rail.
enum AppLayout { mobile, tablet, desktop }

/// The one place that knows where the layouts switch.
abstract final class AppBreakpoints {
  static const double tablet = 768;
  static const double desktop = 1280;

  static AppLayout layoutFor(double width) => width < tablet
      ? AppLayout.mobile
      : width < desktop
      ? AppLayout.tablet
      : AppLayout.desktop;
}

/// Builds for the layout of the space it is given, not of the whole screen.
class AppLayoutBuilder extends StatelessWidget {
  const AppLayoutBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, AppLayout layout) builder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) =>
        builder(context, AppBreakpoints.layoutFor(constraints.maxWidth)),
  );
}

extension AppThemeContext on BuildContext {
  /// The colours of the glass style for the current theme.
  GlassTokens get glass =>
      Theme.of(this).extension<GlassTokens>() ?? GlassTokens.light;
}
