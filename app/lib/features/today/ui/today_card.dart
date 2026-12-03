import 'dart:async';

import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/calendar/ui/calendar_labels.dart';
import 'package:commandvibe/features/today/data/today_models.dart';
import 'package:commandvibe/features/today/ui/roulette_motion.dart';
import 'package:commandvibe/features/today/ui/roulette_wheel.dart';
import 'package:commandvibe/features/today/ui/today_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

/// The "Today" card of the group home: wires the view model to the services.
class TodayCard extends StatefulWidget {
  const TodayCard({
    super.key,
    required this.groupId,
    this.between,
    this.onOpenDay,
  });

  final String groupId;

  /// Shown under the task (the day's progress).
  final Widget? between;

  /// Opens the open day, to add or change my photo.
  final ValueChanged<int>? onOpenDay;

  @override
  State<TodayCard> createState() => _TodayCardState();
}

class _TodayCardState extends State<TodayCard>
    with AutomaticKeepAliveClientMixin<TodayCard> {
  TodayViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel == null) {
      final services = ServicesScope.of(context);
      _viewModel = TodayViewModel(
        services.today,
        services.realtime,
        groupId: widget.groupId,
      )..start();
    }
  }

  /// The tab is one list: without this a card scrolled out of it is rebuilt and reloaded on the way back.
  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final viewModel = _viewModel!;
    final progress = context
        .getInheritedWidgetOfExactType<GroupLiveScope>()
        ?.live
        .progress;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        ListenableBuilder(
          listenable: Listenable.merge([viewModel, ?progress]),
          builder: (context, _) {
            final state = viewModel.state;
            final day = state is TodayOpen && state.task != null
                ? state.dayIndex
                : null;
            final open = widget.onOpenDay;
            final done = day == null ? null : progress?.value?.dayOf(day)?.mine;
            return TodayCardBody(
              viewModel: viewModel,
              done: done,
              // Someone who does not play has nothing to add in the day window.
              onOpen: day == null || open == null || done == null
                  ? null
                  : () => open(day),
            );
          },
        ),
        ?widget.between,
      ],
    );
  }
}

/// What the card shows for each stage of the day.
class TodayCardBody extends StatelessWidget {
  const TodayCardBody({
    super.key,
    required this.viewModel,
    this.done,
    this.onOpen,
  });

  final TodayViewModel viewModel;

  /// Whether I did the open day's task; null where there is nothing to mark.
  final bool? done;

  /// A tap on the card while the day is open.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => _tappable(
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(l10n.todayTitle, style: text.labelLarge),
                  ),
                  if (done case final done?
                      when viewModel.state is TodayOpen) ...[
                    Chip(
                      key: const Key('today-mine'),
                      visualDensity: VisualDensity.compact,
                      avatar: Icon(
                        done
                            ? Icons.check_circle
                            : Icons.radio_button_unchecked,
                        size: 18,
                      ),
                      label: Text(done ? l10n.photoDone : l10n.taskNotDone),
                    ),
                  ],
                  if (onOpen != null) const Icon(Icons.chevron_right),
                ],
              ),
              _stage(context, viewModel.state),
              if (viewModel.message != null)
                FormMessage(switch (viewModel.message!) {
                  TodayMessage.turnOver => l10n.todayTurnOver,
                  TodayMessage.voteClosed => l10n.voteClosedMessage,
                  TodayMessage.failed => l10n.genericError,
                }),
              if (viewModel.loadFailed) FormMessage(l10n.networkError),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tappable(Widget card) => onOpen == null
      ? card
      : Semantics(
          button: true,
          child: GestureDetector(
            key: const Key('today-card'),
            behavior: HitTestBehavior.opaque,
            onTap: onOpen,
            child: card,
          ),
        );

  Widget _stage(BuildContext context, TodayState state) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final text = Theme.of(context).textTheme;
    return switch (state) {
      TodayLoading() => const Center(child: CircularProgressIndicator()),
      TodayNotConfigured() => Text(l10n.todayNotConfigured),
      TodayBeforeStart(:final opensAt) => Text(
        l10n.todayBeforeStart(
          DateFormat.MMMd(locale.toString()).add_Hm().format(opensAt.toLocal()),
        ),
      ),
      TodayWaiting(pickerMemberId: null, :final canStartWheel) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            canStartWheel ? l10n.meetingStartHint : l10n.meetingWaiting,
            style: text.titleMedium,
          ),
          if (canStartWheel)
            FilledButton.icon(
              key: const Key('start-people-wheel'),
              onPressed: viewModel.pickMember,
              icon: const Icon(Icons.groups),
              label: Text(l10n.meetingStart),
            ),
        ],
      ),
      TodayPickingPeople(:final dayIndex, :final motion, :final names) =>
        Column(
          spacing: 8,
          children: [
            SpinningWheel(
              key: ValueKey('people-$dayIndex'),
              motion: motion,
              doors: List.generate(names.length, (index) => index),
              labels: names,
              onFinished: viewModel.peopleWheelFinished,
            ),
            Text(l10n.meetingPicking),
          ],
        ),
      TodayWaiting(
        :final isMyTurn,
        :final deadline,
        :final pickerName,
        :final mode,
      ) =>
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              isMyTurn && mode == GameMode.relay
                  ? l10n.relayMine
                  : isMyTurn && mode == GameMode.comeback
                  ? l10n.comebackMine
                  : isMyTurn
                  ? l10n.todayWaitingMine
                  : pickerName != null
                  ? l10n.meetingPicked(pickerName)
                  : l10n.todayWaitingOther,
              style: text.titleMedium,
            ),
            if (deadline != null)
              Text(
                l10n.todaySpinUntil(
                  DateFormat.Hm(locale.toString()).format(deadline.toLocal()),
                ),
              ),
            if (isMyTurn)
              FilledButton(
                key: const Key('spin-button'),
                onPressed: viewModel.spin,
                child: Text(l10n.todaySpin),
              ),
          ],
        ),
      TodaySpinning(:final dayIndex, :final motion, :final doors) => Column(
        spacing: 8,
        children: [
          SpinningWheel(
            key: ValueKey('wheel-$dayIndex'),
            motion: motion,
            doors: doors,
            onFinished: viewModel.animationFinished,
          ),
          Text(l10n.todaySpinning),
        ],
      ),
      TodayVoting(:final vote, :final canClose) => VotePanel(
        vote: vote,
        canClose: canClose,
        onVote: viewModel.vote,
        onClose: viewModel.closeVote,
      ),
      TodaySurpriseWaiting() => Text(
        l10n.surpriseWaiting,
        style: text.titleMedium,
      ),
      TodayOpen(:final task, :final doubleUntil, :final pair) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          _task(context, task),
          if (doubleUntil != null)
            Text(
              l10n.surpriseDouble(
                DateFormat.Hm(locale.toString()).format(doubleUntil.toLocal()),
              ),
              style: text.titleSmall,
            ),
          if (pair.isNotEmpty)
            Text(
              l10n.pairWith(
                pair.map((partner) => partner.displayName).join(', '),
              ),
            ),
        ],
      ),
      TodayFinished(:final task) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          if (task != null) _task(context, task),
          Text(l10n.todayFinished),
          FilledButton.icon(
            key: const Key('open-final'),
            onPressed: () => context.push('/g/${viewModel.groupId}/final'),
            icon: const Icon(Icons.emoji_events),
            label: Text(l10n.finalOpen),
          ),
        ],
      ),
    };
  }

  Widget _task(BuildContext context, TaskItem? task) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final text = Theme.of(context).textTheme;
    if (task == null) {
      return Text(l10n.todayLoadingTask);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Text(task.title.forLanguage(language), style: text.headlineSmall),
        Text(task.description.forLanguage(language)),
      ],
    );
  }
}

/// Vote mode: three closed cards (categories only), my pick, and the organizer's way to end it.
class VotePanel extends StatelessWidget {
  const VotePanel({
    super.key,
    required this.vote,
    required this.canClose,
    required this.onVote,
    required this.onClose,
  });

  final VoteInfo vote;
  final bool canClose;

  /// Null on the meeting room's screen, which only shows the cards.
  final ValueChanged<int>? onVote;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Text(l10n.voteTitle, style: text.titleMedium),
        Text(
          l10n.voteHint(
            DateFormat.Hm(locale).format(vote.deadlineAt.toLocal()),
          ),
        ),
        for (final (index, option) in vote.options.indexed)
          Card(
            key: Key('vote-$index'),
            color: vote.myVote == index ? scheme.primaryContainer : null,
            child: InkWell(
              onTap: onVote == null ? null : () => onVote!(index),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Text(
                      vote.myVote == index
                          ? '${l10n.voteCard(index + 1)} · ${l10n.voteMine}'
                          : l10n.voteCard(index + 1),
                      style: text.titleSmall,
                    ),
                    if (option.custom)
                      Text(l10n.voteCustom)
                    else
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final category in option.categories)
                            Chip(label: Text(l10n.category(category))),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
        Text(l10n.voteTotal(vote.total)),
        if (canClose)
          OutlinedButton(
            key: const Key('close-vote'),
            onPressed: onClose,
            child: Text(l10n.voteClose),
          ),
      ],
    );
  }
}

/// The turning wheel under a fixed pointer; plays [motion] and reports when it stops.
class SpinningWheel extends StatefulWidget {
  const SpinningWheel({
    super.key,
    required this.motion,
    required this.doors,
    required this.onFinished,
    this.labels,
  });

  final RouletteMotion motion;
  final List<int> doors;

  /// Names around the meeting's people wheel.
  final List<String>? labels;
  final VoidCallback onFinished;

  @override
  State<SpinningWheel> createState() => _SpinningWheelState();
}

class _SpinningWheelState extends State<SpinningWheel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _delay;

  @override
  void initState() {
    super.initState();
    final motion = widget.motion;
    _controller = AnimationController(
      vsync: this,
      duration: motion.animationDuration,
      value:
          motion.startOffset.inMicroseconds /
          motion.animationDuration.inMicroseconds,
    )..addStatusListener(_onStatus);
    // A spin still ahead on the server's clock starts when that moment comes.
    if (motion.delay == Duration.zero) {
      _controller.forward();
    } else {
      _delay = Timer(motion.delay, _controller.forward);
    }
  }

  void _onStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      widget.onFinished();
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = widget.motion;
    return Stack(
      alignment: Alignment.topCenter,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 20),
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) => RouletteWheel(
              doors: widget.doors,
              labels: widget.labels,
              angle: rouletteAngle(
                elapsed: Duration(
                  microseconds:
                      (_controller.value *
                              motion.animationDuration.inMicroseconds)
                          .round(),
                ),
                duration: motion.animationDuration,
                doorCount: motion.doorCount,
                winnerIndex: motion.winnerIndex,
              ),
            ),
          ),
        ),
        Icon(
          Icons.arrow_drop_down,
          size: 48,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ],
    );
  }
}
