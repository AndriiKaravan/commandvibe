import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:flutter/material.dart';

/// The platform's page transition with every page painted on its own background.
///
/// The scaffolds are transparent so the glass sits on one coloured backdrop; without this the page
/// underneath showed through the one sliding over it: two titles, the same photo twice.
class OpaquePageTransitions extends PageTransitionsBuilder {
  const OpaquePageTransitions(this.platform);

  final PageTransitionsBuilder platform;

  @override
  Duration get transitionDuration => platform.transitionDuration;

  @override
  Duration get reverseTransitionDuration => platform.reverseTransitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      platform.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => platform.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    GlassBackground(child: child),
  );
}

/// Flutter's own transitions per platform, each with an opaque page.
const opaquePageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: OpaquePageTransitions(
      PredictiveBackPageTransitionsBuilder(),
    ),
    TargetPlatform.iOS: OpaquePageTransitions(
      CupertinoPageTransitionsBuilder(),
    ),
    TargetPlatform.macOS: OpaquePageTransitions(
      CupertinoPageTransitionsBuilder(),
    ),
    TargetPlatform.windows: OpaquePageTransitions(ZoomPageTransitionsBuilder()),
    TargetPlatform.linux: OpaquePageTransitions(ZoomPageTransitionsBuilder()),
  },
);
