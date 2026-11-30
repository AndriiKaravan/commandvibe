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

/// The page's own title bar, or none where the shell already draws one.
PreferredSizeWidget? pageAppBar(
  BuildContext context, {
  required String title,
  List<Widget> actions = const [],
}) => ShellChrome.hasTopBarOf(context)
    ? null
    : AppBar(
        title: Text(title),
        backgroundColor: Colors.transparent,
        actions: actions,
      );
