import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/features/avatars/member_avatar.dart';
import 'package:commandvibe/features/screen/data/screen_models.dart';
import 'package:commandvibe/features/screen/ui/screen_view_model.dart';
import 'package:commandvibe/features/today/ui/today_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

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
  const BigScreenBody({super.key, required this.viewModel});

  final ScreenViewModel viewModel;

  @override
  Widget build(BuildContext context) {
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
    final side = _Side(data: data);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 24,
        children: [
          Text(
            data.groupName,
            style: text.displaySmall?.copyWith(fontWeight: FontWeight.w800),
          ),
          Expanded(
            child: WindowSizeBuilder(
              builder: (context, size) => size == WindowSize.expanded
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.max,
                      spacing: 32,
                      children: [
                        Expanded(flex: 3, child: stage),
                        Expanded(flex: 2, child: side),
                      ],
                    )
                  : ListView(
                      children: [stage, const SizedBox(height: 24), side],
                    ),
            ),
          ),
        ],
      ),
    );
  }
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
  const _Side({required this.data});

  final ScreenData data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final progress = data.progress;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 24,
      children: [
        if (progress != null && progress.total > 0)
          GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Text(
                  l10n.screenProgress(progress.done, progress.total),
                  style: text.headlineSmall,
                ),
                LinearProgressIndicator(
                  value: progress.done / progress.total,
                  minHeight: 14,
                  borderRadius: BorderRadius.circular(7),
                ),
              ],
            ),
          ),
        if (data.leaders.isNotEmpty)
          GlassPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Text(l10n.screenLeaders, style: text.titleLarge),
                for (final leader in data.leaders)
                  Row(
                    spacing: 12,
                    children: [
                      Text('${leader.rank}', style: text.headlineSmall),
                      MemberAvatar(
                        displayName: leader.displayName,
                        avatar: leader.avatar,
                        size: 40,
                      ),
                      Expanded(
                        child: Text(
                          leader.displayName,
                          style: text.headlineSmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text('${leader.points}', style: text.headlineSmall),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
