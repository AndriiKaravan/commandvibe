import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// "7 of 12 have done it" with the bar towards the shared goal, and the daily nudge.
class DayProgressCard extends StatelessWidget {
  const DayProgressCard({
    super.key,
    required this.day,
    this.nudgedToday = false,
    this.onNudge,
  });

  final DayProgress? day;

  /// Whether this player already nudged the others today.
  final bool nudgedToday;

  /// Nudges everyone who has not done it yet; returns how many were reached.
  final Future<int> Function()? onNudge;

  @override
  Widget build(BuildContext context) {
    final progress = day;
    if (progress == null || progress.total == 0) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Text(l10n.progressTitle, style: text.labelLarge),
          Text(
            l10n.progressCount(progress.done, progress.total),
            style: text.titleMedium,
          ),
          LinearProgressIndicator(
            value: progress.share,
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
          if (progress.goalReached)
            Row(
              key: const Key('goal-reached'),
              spacing: 6,
              children: [
                const Icon(Icons.celebration, size: 18),
                Text(l10n.progressGoalReached),
              ],
            )
          else
            Text(l10n.progressGoalHint, style: text.bodySmall),
          if (onNudge != null &&
              progress.mine != null &&
              progress.done < progress.total)
            _NudgeButton(used: nudgedToday, onNudge: onNudge!),
        ],
      ),
    );
  }
}

/// Anonymous: the player never learns who was nudged, only how many.
class _NudgeButton extends StatefulWidget {
  const _NudgeButton({required this.used, required this.onNudge});

  final bool used;
  final Future<int> Function() onNudge;

  @override
  State<_NudgeButton> createState() => _NudgeButtonState();
}

class _NudgeButtonState extends State<_NudgeButton> {
  int? _reached;
  bool _busy = false;
  bool _failed = false;

  Future<void> _nudge() async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final reached = await widget.onNudge();
      if (mounted) {
        setState(() => _reached = reached);
      }
    } on Exception {
      if (mounted) {
        setState(() => _failed = true);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reached = _reached;
    if (reached != null) {
      return Text(l10n.nudgeSent(reached));
    }
    if (widget.used) {
      return Text(l10n.nudgeUsed);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OutlinedButton.icon(
          key: const Key('nudge'),
          onPressed: _busy ? null : _nudge,
          icon: const Icon(Icons.waving_hand_outlined),
          label: Text(l10n.nudgeAction),
        ),
        if (_failed) Text(l10n.genericError),
      ],
    );
  }
}
