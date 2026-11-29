import 'package:commandvibe/features/jokers/ui/jokers_card.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/realtime/live_loader.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/tab_page.dart';
import 'package:commandvibe/features/progress/ui/day_progress_card.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/features/standings/ui/my_place_card.dart';
import 'package:commandvibe/features/today/ui/events_card.dart';
import 'package:commandvibe/features/today/ui/events_view_model.dart';
import 'package:commandvibe/features/today/ui/today_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The "Today" tab: the day's task and photos, how the group is doing, my place, what just happened.
class TodayTab extends StatefulWidget {
  const TodayTab({super.key, required this.groupId});

  final String groupId;

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState extends State<TodayTab> {
  EventsViewModel? _events;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_events != null) {
      return;
    }
    final standings = GroupLive.of(context).standings;
    _events = EventsViewModel(
      ServicesScope.of(context).realtime,
      groupId: widget.groupId,
      nameOf: (memberId) {
        for (final item in standings.value?.items ?? const <StandingItem>[]) {
          if (item.memberId == memberId) {
            return item.displayName;
          }
        }
        return null;
      },
    )..start();
    _standings = standings;
    standings.addListener(_onStandings);
    _onStandings();
    _progress = GroupLive.of(context).progress..addListener(_onProgress);
    _onProgress();
  }

  LiveLoader<Standings>? _standings;

  void _onStandings() => _events?.standingsChanged(_standings?.value);

  LiveLoader<GameProgress>? _progress;

  /// Three days in a row is the last step of the players' funnel; logged once per group.
  void _onProgress() {
    if (_progress?.value?.hasThreeDayStreak ?? false) {
      ServicesScope.of(
        context,
      ).analytics.logOnce(AnalyticsEvent.streak3Days, widget.groupId);
    }
  }

  @override
  void dispose() {
    _standings?.removeListener(_onStandings);
    _progress?.removeListener(_onProgress);
    _events?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final live = GroupLive.of(context);
    return TabPage(
      title: AppLocalizations.of(context).tabToday,
      secondary: [
        ListenableBuilder(
          listenable: live.standings,
          builder: (context, _) => MyPlaceCard(standings: live.standings.value),
        ),
        const SizedBox(height: 16),
        EventsCard(viewModel: _events!),
      ],
      children: [
        TodayCard(
          groupId: widget.groupId,
          between: ListenableBuilder(
            listenable: live.progress,
            builder: (context, _) => DayProgressCard(
              day: live.progress.value?.current,
              nudgedToday: live.progress.value?.nudgedToday ?? false,
              onNudge: () async {
                final services = ServicesScope.of(context);
                final reached = await services.progress.nudge(widget.groupId);
                await services.analytics.log(AnalyticsEvent.nudgeSent);
                return reached;
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        JokersCard(groupId: widget.groupId),
        const SizedBox(height: 16),
      ],
    );
  }
}
