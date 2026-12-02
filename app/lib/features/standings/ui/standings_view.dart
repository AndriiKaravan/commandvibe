import 'package:commandvibe/features/jokers/ui/jokers_card.dart';
import 'package:commandvibe/features/today/ui/events_card.dart';
import 'package:commandvibe/features/today/ui/events_view_model.dart';
import 'package:commandvibe/features/prizes/ui/prizes_card.dart';
import 'package:commandvibe/features/prizes/data/prizes_models.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/realtime/live_loader.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/ui/tab_page.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/features/points/ui/points_journal_view.dart';
import 'package:commandvibe/features/standings/ui/rank_trend.dart';
import 'package:commandvibe/features/standings/ui/rating_tabs.dart';
import 'package:commandvibe/features/standings/ui/your_place_card.dart';
import 'package:commandvibe/features/standings/ui/standings_list.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:commandvibe/core/ui/status_message.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The "Rating" tab: the live board, with arrows for who just moved.
class StandingsView extends StatefulWidget {
  const StandingsView({
    super.key,
    required this.groupId,
    this.initialTab = 0,
    this.linkKey = 0,
  });

  final String groupId;

  /// 1 opens the points log (`/rating?tab=journal`).
  final int initialTab;
  final int linkKey;

  @override
  State<StandingsView> createState() => _StandingsViewState();
}

class _StandingsViewState extends State<StandingsView> {
  LiveLoader<Standings>? _loader;
  Standings? _shown;
  Map<String, int> _trend = const {};
  Future<Prizes>? _prizes;
  EventsViewModel? _events;

  void _onStandings() => _events?.standingsChanged(_loader?.value);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loader != null) {
      return;
    }
    _prizes = ServicesScope.of(context).prizes.load(widget.groupId);
    final loader = _loader = GroupLive.of(context).standings;
    _events = EventsViewModel(
      ServicesScope.of(context).realtime,
      groupId: widget.groupId,
      nameOf: (memberId) {
        for (final item in loader.value?.items ?? const <StandingItem>[]) {
          if (item.memberId == memberId) {
            return item.displayName;
          }
        }
        return null;
      },
    )..start();
    loader.addListener(_onLoaded);
    loader.addListener(_onStandings);
    _onStandings();
    // Show what the group already has, without waiting for the next change.
    _shown = loader.value;
  }

  void _onLoaded() {
    final next = _loader?.value;
    if (next == null) {
      return;
    }
    final moved = RankTrend.between(_shown?.items, next.items);
    setState(() {
      // Arrows stay until somebody else moves, so a quiet reload does not erase them.
      if (moved.isNotEmpty) {
        _trend = moved;
      }
      _shown = next;
    });
  }

  @override
  void dispose() {
    _loader?.removeListener(_onLoaded);
    _loader?.removeListener(_onStandings);
    _events?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final shown = _shown;
    final prizes = FutureBuilder<Prizes>(
      future: _prizes,
      // Prizes are an extra: a failed read simply shows none.
      builder: (context, snapshot) => snapshot.hasData
          ? PrizesCard(prizes: snapshot.data!)
          : const SizedBox.shrink(),
    );
    return TabPage(
      title: l10n.tabRating,
      secondary: [
        // A player's own jokers; an organizer who does not play has none.
        if (shown?.me != null) ...[
          JokersCard(groupId: widget.groupId),
          const SizedBox(height: AppSpacing.md),
        ],
        EventsCard(viewModel: _events!),
        const SizedBox(height: AppSpacing.md),
        prizes,
      ],
      children: [
        if (shown == null)
          // Listens itself: a failed first load sends no value to [_onLoaded].
          LoaderStatus(loader: _loader!)
        else ...[
          YourPlaceCard(standings: shown),
          if (shown.me != null && shown.items.isNotEmpty)
            const SizedBox(height: AppSpacing.md),
          // Only a player has points of their own: for an organizer who does not play the log is closed.
          if (shown.me == null)
            _leaders(l10n, shown)
          else
            RatingTabs(
              initialIndex: widget.initialTab,
              linkKey: widget.linkKey,
              leaders: _leaders(l10n, shown),
              journal: PointsJournalPane(groupId: widget.groupId),
            ),
        ],
      ],
    );
  }

  Widget _leaders(AppLocalizations l10n, Standings shown) => AppCard(
    title: l10n.ratingTabLeaders,
    child: StandingsList(
      items: shown.items,
      trend: _trend,
      onOpenHelp: () => context.push('/help/player'),
    ),
  );
}
