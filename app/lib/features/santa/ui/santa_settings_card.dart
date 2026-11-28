import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/features/santa/data/santa_models.dart';
import 'package:commandvibe/features/santa/ui/santa_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Organizer: the draw date, the budget and the exchange day; the draw date is fixed once drawn.
class SantaSettingsCard extends StatefulWidget {
  const SantaSettingsCard({
    super.key,
    required this.viewModel,
    required this.state,
    this.now,
  });

  final SantaViewModel viewModel;
  final SantaState state;

  /// The clock for the default dates; tests pass a fixed one.
  final DateTime Function()? now;

  @override
  State<SantaSettingsCard> createState() => _SantaSettingsCardState();
}

class _SantaSettingsCardState extends State<SantaSettingsCard> {
  late DateTime _drawAt;
  DateTime? _exchange;
  late final TextEditingController _budget;

  @override
  void initState() {
    super.initState();
    final now = (widget.now ?? DateTime.now)();
    final week = DateTime(now.year, now.month, now.day + 7, 10);
    _drawAt = widget.state.drawAt?.toLocal() ?? week;
    _exchange = switch (widget.state.exchangeDate) {
      final String date => DateTime.parse(date),
      null => null,
    };
    _budget = TextEditingController(text: widget.state.budget);
  }

  @override
  void dispose() {
    _budget.dispose();
    super.dispose();
  }

  Future<void> _pickDrawAt() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _drawAt,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null || !mounted) {
      return;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_drawAt),
    );
    setState(() {
      _drawAt = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _drawAt.hour,
        time?.minute ?? _drawAt.minute,
      );
    });
  }

  Future<void> _pickExchange() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _exchange ?? _drawAt.add(const Duration(days: 7)),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date != null) {
      setState(() => _exchange = date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final viewModel = widget.viewModel;
    final drawn = widget.state.drawn;
    final exchange = _exchange;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(
            l10n.santaSettings,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          ListTile(
            key: const Key('santa-draw-at'),
            contentPadding: EdgeInsets.zero,
            enabled: !drawn,
            leading: const Icon(Icons.casino_outlined),
            title: Text(l10n.santaPickDrawDate),
            subtitle: Text(DateFormat.MMMMd(locale).add_Hm().format(_drawAt)),
            onTap: drawn ? null : _pickDrawAt,
          ),
          ListTile(
            key: const Key('santa-exchange'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.card_giftcard),
            title: Text(l10n.santaPickExchange),
            subtitle: exchange == null
                ? null
                : Text(DateFormat.MMMMd(locale).format(exchange)),
            onTap: _pickExchange,
          ),
          TextField(
            key: const Key('santa-budget'),
            controller: _budget,
            maxLength: maxSantaBudget,
            decoration: InputDecoration(
              labelText: l10n.santaBudgetLabel,
              errorText: switch (viewModel.budgetProblem) {
                final problem? => fieldProblemText(
                  l10n,
                  problem,
                  max: maxSantaBudget,
                ),
                null => null,
              },
            ),
          ),
          FilledButton(
            key: const Key('santa-save'),
            onPressed: viewModel.busy
                ? null
                : () => viewModel.configure(
                    drawAt: _drawAt,
                    budget: _budget.text,
                    exchangeDate: exchange == null
                        ? null
                        : DateFormat('yyyy-MM-dd').format(exchange),
                  ),
            child: Text(
              widget.state.enabled ? l10n.santaSave : l10n.santaEnable,
            ),
          ),
        ],
      ),
    );
  }
}
