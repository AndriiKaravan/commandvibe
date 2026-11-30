import 'package:commandvibe/core/ui/page_heading.dart';
import 'package:commandvibe/core/ui/shell_chrome.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/features/groups/ui/group_notices.dart';
import 'package:commandvibe/features/notifications/ui/group_bell.dart';
import 'package:flutter/material.dart';

/// A tab's scrollable page under a transparent app bar.
///
/// One centred column up to [maxWidth]; on a large screen [secondary] moves into a
/// second pane beside it, otherwise it follows the main content.
class TabPage extends StatelessWidget {
  const TabPage({
    super.key,
    required this.title,
    required this.children,
    this.secondary = const [],
    this.maxWidth = singleColumnMaxWidth,
    this.primaryFlex = 3,
    this.secondaryFlex = 2,
  });

  final String title;
  final List<Widget> children;
  final List<Widget> secondary;
  final double maxWidth;

  /// The shares of the two panes on a desktop: 3 to 2 by default, 13 to 7 for a 65/35 page.
  final int primaryFlex;
  final int secondaryFlex;

  @override
  Widget build(BuildContext context) {
    final heading = ShellChrome.hasTopBarOf(context)
        ? [PageHeading(title)]
        : const <Widget>[];
    return Scaffold(
      appBar: pageAppBar(context, title: title, actions: const [GroupBell()]),
      body: SafeArea(
        child: WindowSizeBuilder(
          builder: (context, size) =>
              size == WindowSize.expanded && secondary.isNotEmpty
              ? _twoPanes(heading)
              : _oneColumn(heading),
        ),
      ),
    );
  }

  Widget _oneColumn(List<Widget> heading) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: ListView(
        key: const Key('tab-primary-pane'),
        padding: const EdgeInsets.all(16),
        children: [...heading, const GroupNotices(), ...children, ...secondary],
      ),
    ),
  );

  Widget _twoPanes(List<Widget> heading) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: twoPaneMaxWidth),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: primaryFlex,
            child: ListView(
              key: const Key('tab-primary-pane'),
              padding: const EdgeInsets.fromLTRB(24, 16, 12, 24),
              children: [...heading, const GroupNotices(), ...children],
            ),
          ),
          Expanded(
            flex: secondaryFlex,
            child: ListView(
              key: const Key('tab-secondary-pane'),
              padding: const EdgeInsets.fromLTRB(12, 16, 24, 24),
              children: secondary,
            ),
          ),
        ],
      ),
    ),
  );
}
