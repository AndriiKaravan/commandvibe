import 'package:commandvibe/core/onboarding/onboarding.dart';
import 'package:flutter/material.dart';
import 'package:ks_core/ks_core.dart';

/// The app's tutorials above [child], in the person's [language].
///
/// The tutorial bubble from the shared library puts its "Next" button in a [Row] next to "Skip", and
/// the theme's full-width filled button would push it off the screen. Only the bubble gets the narrow
/// style: [child] gets the app's own theme back.
class AppTutorialHost extends StatelessWidget {
  const AppTutorialHost({
    super.key,
    required this.controller,
    required this.language,
    required this.child,
  });

  final TutorialController controller;
  final String language;
  final Widget? child;

  @override
  Widget build(BuildContext context) => TutorialHost(
    controller: controller,
    labels: onboardingLabels(language),
    child: child,
  );
}
