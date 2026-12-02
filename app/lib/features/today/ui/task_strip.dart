import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/features/today/ui/today_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The task of the day in one line above the feed: the game's main action is a tap away from the
/// first screen; the card with everything about it is on the calendar.
class TaskStrip extends StatefulWidget {
  const TaskStrip({super.key, required this.groupId, required this.onOpen});

  final String groupId;
  final VoidCallback onOpen;

  @override
  State<TaskStrip> createState() => _TaskStripState();
}

class _TaskStripState extends State<TaskStrip> {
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

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel!,
    builder: (context, _) =>
        TaskStripBody(state: _viewModel!.state, onOpen: widget.onOpen),
  );
}

/// Nothing before the game, after it, or while the day is still loading.
class TaskStripBody extends StatelessWidget {
  const TaskStripBody({super.key, required this.state, required this.onOpen});

  final TodayState state;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final line = switch (state) {
      TodayOpen(task: final task?) => l10n.taskStripOpen(
        task.title.forLanguage(language),
      ),
      TodayOpen() ||
      TodayWaiting() ||
      TodayPickingPeople() => l10n.taskStripChoosing,
      _ => null,
    };
    if (line == null) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: GlassPanel(
        padding: EdgeInsets.zero,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: const Key('task-strip'),
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                spacing: 8,
                children: [
                  const Icon(Icons.photo_camera_outlined),
                  Expanded(
                    child: Text(
                      line,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  const Icon(Icons.arrow_forward),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
