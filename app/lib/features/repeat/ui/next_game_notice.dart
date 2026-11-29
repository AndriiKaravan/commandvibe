import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// A player of a finished game: the organizer's next game with this team, one tap away.
class NextGameNotice extends StatefulWidget {
  const NextGameNotice({super.key, required this.name, required this.onJoin});

  final String name;

  /// Joins after the player agreed; a thrown error keeps the notice for another try.
  final Future<void> Function() onJoin;

  @override
  State<NextGameNotice> createState() => _NextGameNoticeState();
}

class _NextGameNoticeState extends State<NextGameNotice> {
  bool _busy = false;

  Future<void> _join() async {
    final l10n = AppLocalizations.of(context);
    final agreed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.nextGameTitle(widget.name)),
        content: Text(l10n.nextGameConfirmBody),
        actions: [
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.nextGameJoin),
          ),
        ],
      ),
    );
    if (agreed != true || !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.onJoin();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: const Key('next-game-notice'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text(
            l10n.nextGameTitle(widget.name),
            style: TextStyle(
              color: scheme.onPrimaryContainer,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            l10n.nextGameBody,
            style: TextStyle(color: scheme.onPrimaryContainer),
          ),
          FilledButton.icon(
            onPressed: _busy ? null : _join,
            icon: const Icon(Icons.group_add),
            label: Text(l10n.nextGameJoin),
          ),
        ],
      ),
    );
  }
}
