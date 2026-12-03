import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/features/progress/ui/day_progress_card.dart';
import 'package:commandvibe/features/today/ui/today_card.dart';
import 'package:commandvibe/features/jokers/ui/jokers_link.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/realtime/live_loader.dart';
import 'package:commandvibe/core/server_clock.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/status_message.dart';
import 'package:commandvibe/core/ui/tab_page.dart';
import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/features/calendar/ui/day_sheet.dart';
import 'package:commandvibe/features/calendar/ui/days_summary.dart';
import 'package:commandvibe/features/calendar/ui/doors_grid.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The calendar before the organizer has set the game up: their next step, or a reason to wait.
class DaysNoGame extends StatelessWidget {
  const DaysNoGame({super.key, required this.isOwner, required this.onSetup});

  final bool isOwner;
  final VoidCallback onSetup;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return StatusMessage(
      icon: Icons.calendar_month_outlined,
      title: l10n.daysNoGame,
      body: isOwner ? l10n.daysNoGameOwnerBody : l10n.daysNoGamePlayerBody,
      actionLabel: isOwner ? l10n.daysSetupAction : null,
      actionIcon: Icons.tune,
      onAction: isOwner ? onSetup : null,
    );
  }
}

/// The day the inspector shows before anybody picks one: today, or the last day once the game is over.
CalendarDay? defaultInspectorDay(
  List<CalendarDay> days,
  GameProgress? progress,
) {
  if (days.isEmpty) {
    return null;
  }
  final today = progress?.currentDay;
  for (final day in days) {
    if (day.dayIndex == today) {
      return day;
    }
  }
  if (today != null) {
    return days.last;
  }
  final opened = days.where((day) => day.state != DayState.closed);
  return opened.isEmpty ? null : opened.last;
}

/// The "Calendar" tab: every door of the game, and the one place to catch up on missed days.
class DaysView extends StatefulWidget {
  const DaysView({super.key, required this.groupId});

  final String groupId;

  @override
  State<DaysView> createState() => _DaysViewState();
}

class _DaysViewState extends State<DaysView> {
  LiveLoader<Calendar>? _calendar;
  ServerClock _clock = const ServerClock.device();
  CalendarDay? _selected;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_calendar != null) {
      return;
    }
    final services = ServicesScope.of(context);
    _calendar =
        LiveLoader<Calendar>(
            services.realtime,
            topic: 'group:${widget.groupId}',
            reloadOn: const {
              'day.opened',
              'photos.revealed',
              'roulette.spin',
              'roulette.waiting',
              'game.finished',
            },
            load: () => services.calendar.calendar(widget.groupId),
          )
          ..addListener(_syncClock)
          ..start();
    _progress = GroupLive.of(context).progress..addListener(_onProgress);
    _onProgress();
  }

  /// The device clock may be off; the server's time anchors the reveal marks, and keeps running.
  void _syncClock() {
    final loaded = _calendar?.value;
    if (loaded != null) {
      _clock = ServerClock.sync(serverTime: loaded.serverTime);
    }
  }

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
    _progress?.removeListener(_onProgress);
    _calendar?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final calendar = _calendar!;
    final progress = GroupLive.of(context).progress;
    return WindowSizeBuilder(
      builder: (context, size) =>
          _page(context, l10n, calendar, progress, size),
    );
  }

  Widget _page(
    BuildContext context,
    AppLocalizations l10n,
    LiveLoader<Calendar> calendar,
    LiveLoader<GameProgress> progress,
    WindowSize size,
  ) {
    final twoPanes = size == WindowSize.expanded;
    final selected = _selected;
    return TabPage(
      title: l10n.tabDays,
      secondary: [
        if (twoPanes) ...[
          Text(
            l10n.daysInspectorTitle,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: AppSpacing.md),
          ListenableBuilder(
            listenable: Listenable.merge([calendar, progress]),
            builder: (context, _) {
              final shown =
                  selected ??
                  defaultInspectorDay(
                    calendar.value?.days ?? const [],
                    progress.value,
                  );
              return shown == null
                  ? Text(l10n.daysPickHint, key: const Key('days-pick-hint'))
                  : DayDetails(
                      key: ValueKey(shown.dayIndex),
                      groupId: widget.groupId,
                      day: shown,
                    );
            },
          ),
        ],
      ],
      children: [
        ListenableBuilder(
          listenable: Listenable.merge([calendar, progress]),
          builder: (context, _) {
            final loaded = calendar.value;
            if (loaded == null) {
              return calendar.loadFailed
                  ? LoadFailedMessage(onRetry: calendar.reload)
                  : const Center(child: CircularProgressIndicator());
            }
            if (loaded.game == null || loaded.days.isEmpty) {
              return DaysNoGame(
                isOwner: GroupLive.of(context).isOwner,
                onSetup: () => context.go('/g/${widget.groupId}/setup'),
              );
            }
            final live = GroupLive.of(context);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.md,
              children: [
                // The day itself first: its task (or wheel, or vote), doing it, and who has.
                TodayCard(
                  groupId: widget.groupId,
                  onOpenDay: (dayIndex) {
                    final day = loaded.days
                        .where((day) => day.dayIndex == dayIndex)
                        .firstOrNull;
                    if (day == null) {
                      // The day opened after the calendar was read.
                      calendar.reload();
                    } else if (twoPanes) {
                      setState(() => _selected = day);
                    } else {
                      showDaySheet(context, groupId: widget.groupId, day: day);
                    }
                  },
                  between: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppSpacing.md,
                    children: [
                      ListenableBuilder(
                        listenable: live.progress,
                        builder: (context, _) => DayProgressCard(
                          day: live.progress.value?.current,
                          nudgedToday:
                              live.progress.value?.nudgedToday ?? false,
                          onNudge: () async {
                            final services = ServicesScope.of(context);
                            final reached = await services.progress.nudge(
                              widget.groupId,
                            );
                            await services.analytics.log(
                              AnalyticsEvent.nudgeSent,
                            );
                            return reached;
                          },
                        ),
                      ),
                      JokersLink(
                        groupId: widget.groupId,
                        onOpen: () => context.go('/g/${widget.groupId}/rating'),
                      ),
                    ],
                  ),
                ),
                const DaysLegend(),
                DoorsGrid(
                  days: loaded.days,
                  progress: progress.value,
                  now: _clock.now(),
                  onOpen: (day) => twoPanes
                      ? setState(() => _selected = day)
                      : showDaySheet(
                          context,
                          groupId: widget.groupId,
                          day: day,
                        ),
                ),
                ListenableBuilder(
                  listenable: live.standings,
                  builder: (context, _) => DaysProgressLine(
                    progress: progress.value,
                    points: live.standings.value?.me?.points,
                    rank: live.standings.value?.me?.rank,
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
