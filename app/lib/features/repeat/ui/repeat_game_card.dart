import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Organizer, after the final: the same team in a fresh game, with a name and a start day.
class RepeatGameCard extends StatefulWidget {
  const RepeatGameCard({
    super.key,
    required this.groupName,
    required this.onStart,
    this.today,
  });

  final String groupName;

  /// Creates the game; a thrown error is shown under the form.
  final Future<void> Function(String name, DateTime startDate) onStart;

  /// Fixed in tests; the device's day otherwise.
  final DateTime? today;

  @override
  State<RepeatGameCard> createState() => _RepeatGameCardState();
}

class _RepeatGameCardState extends State<RepeatGameCard> {
  static const _maxName = 60;

  late final TextEditingController _name = TextEditingController(
    text: widget.groupName,
  );
  late DateTime _start = _today.add(const Duration(days: 1));
  bool _open = false;
  bool _busy = false;
  bool _failed = false;
  FieldProblem? _nameProblem;

  DateTime get _today {
    final now = widget.today ?? DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: _today,
      lastDate: _today.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _start = picked);
    }
  }

  Future<void> _create() async {
    final problem = checkText(_name.text, max: _maxName);
    setState(() {
      _nameProblem = problem;
      _failed = false;
    });
    if (problem != null) {
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.onStart(_name.text.trim(), _start);
    } on Object {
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
    final locale = Localizations.localeOf(context).toLanguageTag();
    if (!_open) {
      return FilledButton.tonalIcon(
        key: const Key('repeat-game'),
        onPressed: () => setState(() => _open = true),
        icon: const Icon(Icons.replay),
        label: Text(l10n.repeatGameAction),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              l10n.repeatGameAction,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(l10n.repeatGameHint),
            TextField(
              controller: _name,
              maxLength: _maxName,
              decoration: InputDecoration(
                labelText: l10n.repeatGameName,
                errorText: switch (_nameProblem) {
                  final problem? => fieldProblemText(
                    l10n,
                    problem,
                    max: _maxName,
                  ),
                  null => null,
                },
              ),
            ),
            OutlinedButton.icon(
              onPressed: _busy ? null : _pickDate,
              icon: const Icon(Icons.event),
              label: Text(
                l10n.repeatGameStart(DateFormat.yMMMMd(locale).format(_start)),
              ),
            ),
            FilledButton(
              onPressed: _busy ? null : _create,
              child: Text(l10n.repeatGameCreate),
            ),
            if (_failed) FormMessage(l10n.genericError),
          ],
        ),
      ),
    );
  }
}
