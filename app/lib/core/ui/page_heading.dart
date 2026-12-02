import 'dart:ui';

import 'package:commandvibe/core/theme/glass_tokens.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/ui/shell_chrome.dart';
import 'package:flutter/material.dart';

/// The title of a tab as a heading in its content, for the shells that carry the title bar themselves.
class PageHeading extends StatelessWidget {
  const PageHeading(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.md),
    child: Semantics(
      header: true,
      child: Text(title, style: Theme.of(context).textTheme.headlineSmall),
    ),
  );
}

/// The title bar of a page: pages scroll under it, so it blurs what passes behind and ends in a thin
/// line. Where the theme has no blur it is opaque.
PreferredSizeWidget glassAppBar(
  BuildContext context, {
  required Widget title,
  List<Widget> actions = const [],
}) {
  final theme = Theme.of(context);
  final glass = theme.extension<GlassTokens>() ?? GlassTokens.dark;
  final background = theme.colorScheme.surface;
  return AppBar(
    title: title,
    centerTitle: false,
    actions: actions,
    backgroundColor: background.withValues(alpha: glass.blurEnabled ? 0.7 : 1),
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    shape: Border(bottom: BorderSide(color: glass.border)),
    flexibleSpace: glass.blurEnabled
        ? ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
              child: const SizedBox.expand(),
            ),
          )
        : null,
  );
}

/// The page's own title bar, or none where the shell already draws one.
PreferredSizeWidget? pageAppBar(
  BuildContext context, {
  required String title,
  List<Widget> actions = const [],
}) => ShellChrome.hasTopBarOf(context)
    ? null
    : glassAppBar(context, title: Text(title), actions: actions);
