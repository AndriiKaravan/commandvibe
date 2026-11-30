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
  bool _journalOpened = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTabStrip(
          labels: [l10n.ratingTabLeaders, l10n.ratingTabJournal],
          index: _index,
          onChanged: (index) => setState(() {
            _index = index;
            _journalOpened = _journalOpened || index == 1;
          }),
        ),
        const SizedBox(height: AppSpacing.md),
        // The log is built when first opened and kept, so going back and forth does not read it again.
        _tab(visible: _index == 0, child: widget.leaders),
        if (_journalOpened) _tab(visible: _index == 1, child: widget.journal),
      ],
    );
  }

  /// A tab that is not shown neither animates nor takes the keyboard focus.
  Widget _tab({required bool visible, required Widget child}) => Offstage(
    offstage: !visible,
    child: TickerMode(
      enabled: visible,
      child: ExcludeFocus(excluding: !visible, child: child),
    ),
  );
}
