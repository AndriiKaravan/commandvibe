import 'package:commandvibe/core/design/tab_strip.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The leaderboard and the person's own points log under one tab strip.
class RatingTabs extends StatefulWidget {
  const RatingTabs({super.key, required this.leaders, required this.journal});

  final Widget leaders;
  final Widget journal;

  @override
  State<RatingTabs> createState() => _RatingTabsState();
}

class _RatingTabsState extends State<RatingTabs> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTabStrip(
          labels: [l10n.ratingTabLeaders, l10n.ratingTabJournal],
          index: _index,
          onChanged: (index) => setState(() => _index = index),
        ),
        const SizedBox(height: AppSpacing.md),
        // Only the shown tab is built: the log does not load until someone opens it.
        if (_index == 0) widget.leaders else widget.journal,
      ],
    );
  }
}
