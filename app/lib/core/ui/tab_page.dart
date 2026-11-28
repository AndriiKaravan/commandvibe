import 'package:commandvibe/features/notifications/ui/group_bell.dart';
import 'package:commandvibe/features/groups/ui/group_notices.dart';
import 'package:flutter/material.dart';

/// A tab's scrollable page: centred, width-limited, under a transparent app bar.
class TabPage extends StatelessWidget {
  const TabPage({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title),
      backgroundColor: Colors.transparent,
      actions: const [GroupBell()],
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [const GroupNotices(), ...children],
          ),
        ),
      ),
    ),
  );
}
