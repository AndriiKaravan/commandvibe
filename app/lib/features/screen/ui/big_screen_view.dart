import 'dart:async';

import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/features/screen/data/screen_models.dart';
import 'package:commandvibe/features/screen/ui/screen_view_model.dart';
import 'package:commandvibe/features/today/ui/today_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The meeting room's TV: today's task or the wheels, the day's progress and the leaders.
///
/// Opened from a read-only link; there is no session, so nothing here can act.
class BigScreenView extends StatefulWidget {
  const BigScreenView({super.key, required this.token});

  final String token;

  @override
  State<BigScreenView> createState() => _BigScreenViewState();
}

class _BigScreenViewState extends State<BigScreenView> {
  ScreenViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel != null) {
      return;
    }
    final repository = ServicesScope.of(context).screen;
    _viewModel = ScreenViewModel(load: () => repository.view(widget.token))
      ..start();
  }

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: _viewModel!,
        builder: (context, _) => BigScreenBody(viewModel: _viewModel!),
      ),
    ),
  );
}

/// The screen's content without services, so it can be tested alone.
class BigScreenBody extends StatelessWidget {
  const BigScreenBody({
    super.key,
    required this.viewModel,
    this.now = DateTime.now,
  });

  final ScreenViewModel viewModel;

  /// The clock the screen shows; a fixed one keeps a golden image the same from minute to minute.
  final DateTime Function() now;

  /// Text grows with the screen so a room reads it from a few metres: ×1.75 on a 1920 TV.
  static double scaleFor(double width) => (width / 1100).clamp(1.0, 1.9);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => MediaQuery(
      // On top of the reader's own text size, never instead of it.
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(
          MediaQuery.textScalerOf(context).scale(1) *
              scaleFor(constraints.maxWidth),
        ),
      ),
      child: _content(context),
    ),
  );

  Widget _content(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    if (viewModel.gone) {
      return Center(child: Text(l10n.screenGone, style: text.headlineSmall));
    }
    final data = viewModel.data;
    if (data == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final stage = _Stage(viewModel: viewModel);
    final wall = _PhotoWall(photos: data.photos);
    final side = _Side(data: data);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 20,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 24,
            children: [
              Expanded(
                child: Text(
                  data.groupName,
                  style: text.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _Clock(nextDayAt: data.nextDayAt, now: now),
            ],
          ),
          Expanded(
            child: WindowSizeBuilder(
              builder: (context, size) => size == WindowSize.expanded
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 32,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 20,
                            children: [
                              stage,
                              if (data.photos.isNotEmpty) Expanded(child: wall),
                            ],
                          ),
                        ),
                        Expanded(flex: 2, child: side),
                      ],
                    )
                  : ListView(
                      children: [
                        stage,
                        const SizedBox(height: 20),
                        if (data.photos.isNotEmpty)
                          SizedBox(height: 320, child: wall),
                        const SizedBox(height: 20),
                        _Side(data: data, scrolls: false),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The day's photos: in full once revealed to the room, blurred tiles with the name before.
class _PhotoWall extends StatelessWidget {
  const _PhotoWall({required this.photos});

  final List<ScreenPhoto> photos;

  /// The fewest columns that fit every tile in [size]; a TV cannot be scrolled.
  static int columnsFor(int count, Size size, {double gap = 12}) {
    for (var columns = 2; columns < 10; columns++) {
      final tile = (size.width - gap * (columns - 1)) / columns;
      final rows = (count / columns).ceil();
      if (!size.height.isFinite ||
          rows * tile + gap * (rows - 1) <= size.height) {
        return columns;
      }
    }
    return 10;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => GridView.count(
      crossAxisCount: columnsFor(photos.length, constraints.biggest),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      children: [for (final photo in photos) _PhotoTile(photo: photo)],
    ),
  );
}

class _PhotoTile extends StatelessWidget {
  const _PhotoTile({required this.photo});

  final ScreenPhoto photo;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image.network(
          (photo.photoUrl ?? photo.blurUrl).toString(),
          fit: BoxFit.cover,
          semanticLabel: AppLocalizations.of(
            context,
          ).photoOf(photo.displayName),
          errorBuilder: (context, error, stack) =>
              ColoredBox(color: Theme.of(context).colorScheme.surfaceContainer),
        ),
        Align(
          alignment: Alignment.bottomLeft,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(12, 24, 12, 10),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Colors.transparent, Colors.black54],
              ),
            ),
            child: Text(
              photo.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Stage extends StatelessWidget {
  const _Stage({required this.viewModel});

  final ScreenViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final big = text.headlineMedium?.copyWith(fontWeight: FontWeight.w700);
    final language = Localizations.localeOf(context).languageCode;
    return GlassPanel(
      child: switch (viewModel.stage) {
        ScreenNothing() => const SizedBox(height: 120),
        ScreenWaitingMeeting() => Text(l10n.meetingWaiting, style: big),
        ScreenPeopleWheel(:final dayIndex, :final motion, :final names) =>
          Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              SpinningWheel(
                key: ValueKey('screen-people-$dayIndex'),
                motion: motion,
                doors: List.generate(names.length, (index) => index),
                labels: names,
                onFinished: () => viewModel.wheelFinished('people-$dayIndex'),
              ),
              Text(l10n.meetingPicking, style: big),
            ],
          ),
        ScreenWaitingPicker(:final pickerName) => Text(
          pickerName == null
              ? l10n.todayWaitingOther
              : l10n.meetingPicked(pickerName),
          style: big,
        ),
        ScreenDoorsWheel(:final dayIndex, :final motion, :final doors) =>
          Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              SpinningWheel(
                key: ValueKey('screen-doors-$dayIndex'),
                motion: motion,
                doors: doors,
                onFinished: () => viewModel.wheelFinished('doors-$dayIndex'),
              ),
              Text(l10n.todaySpinning, style: big),
            ],
          ),
        ScreenVote(:final vote) => VotePanel(
          vote: vote,
          canClose: false,
          onVote: null,
          onClose: () {},
        ),
        ScreenTask(:final task) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(l10n.todayTitle, style: text.titleLarge),
            Text(
              task.title.forLanguage(language),
              style: text.displaySmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              task.description.forLanguage(language),
              style: text.headlineSmall,
            ),
          ],
        ),
      },
    );
  }
}

class _Side extends StatelessWidget {
  const _Side({required this.data, this.scrolls = true});

  final ScreenData data;

  /// False inside an outer list, which already scrolls.
  final bool scrolls;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final progress = data.progress;
    final children = <Widget>[
      if (progress != null && progress.total > 0) ...[
        GlassPanel(
          child: Row(
            spacing: 24,
            children: [
              SizedBox.square(
                dimension: 140,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: progress.done / progress.total,
                      strokeWidth: 14,
                      strokeCap: StrokeCap.round,
                    ),
                    Center(
                      child: FittedBox(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Text(
                            '${progress.done}/${progress.total}',
                            style: text.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(child: Text(l10n.screenDone, style: text.headlineSmall)),
            ],
          ),
        ),
        const SizedBox(height: 20),
      ],
      if (data.leaders.isNotEmpty)
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(l10n.screenLeaders, style: text.titleLarge),
              for (final leader in data.leaders.take(5))
                Row(
                  spacing: 12,
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text('${leader.rank}', style: text.titleLarge),
                    ),
                    Expanded(
                      child: Text(
                        leader.displayName,
                        style: text.titleLarge,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      '${leader.points}',
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
    ];
    if (!scrolls) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      );
    }
    // A TV cannot scroll: the whole column shrinks to fit the screen's height.
    return LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.topCenter,
        child: SizedBox(
          width: constraints.maxWidth,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// The time now and when the next day opens, so the room knows what comes.
class _Clock extends StatefulWidget {
  const _Clock({required this.nextDayAt, required this.now});

  final DateTime? nextDayAt;
  final DateTime Function() now;

  @override
  State<_Clock> createState() => _ClockState();
}

class _ClockState extends State<_Clock> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 20), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final locale = Localizations.localeOf(context).toString();
    final next = widget.nextDayAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          DateFormat.Hm(locale).format(widget.now()),
          style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        if (next != null)
          Text(
            l10n.screenNextDay(
              DateFormat.MMMMd(locale).add_Hm().format(next.toLocal()),
            ),
            style: text.titleMedium,
          ),
      ],
    );
  }
}
