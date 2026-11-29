import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/features/prizes/data/prizes_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:commandvibe/core/ui/status_message.dart';
import 'package:flutter/material.dart';

/// Organizer: the prize names for the places and nominations, and whether players see them now.
class PrizesEditorView extends StatefulWidget {
  const PrizesEditorView({super.key, required this.groupId});

  final String groupId;

  @override
  State<PrizesEditorView> createState() => _PrizesEditorViewState();
}

class _PrizesEditorViewState extends State<PrizesEditorView> {
  Future<Prizes>? _loading;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loading ??= ServicesScope.of(context).prizes.load(widget.groupId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final repository = ServicesScope.of(context).prizes;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.prizesEditTitle),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: singleColumnMaxWidth),
            child: FutureBuilder<Prizes>(
              future: _loading,
              builder: (context, snapshot) => switch (snapshot) {
                AsyncSnapshot(hasData: true, :final data?) => PrizesForm(
                  initial: data,
                  onSave: (prizes) => repository.save(widget.groupId, prizes),
                ),
                AsyncSnapshot(hasError: true) => LoadFailedMessage(
                  onRetry: () => setState(
                    () => _loading = repository.load(widget.groupId),
                  ),
                ),
                _ => const Center(child: CircularProgressIndicator()),
              },
            ),
          ),
        ),
      ),
    );
  }
}

/// The form itself, without services, so it can be tested alone.
class PrizesForm extends StatefulWidget {
  const PrizesForm({super.key, required this.initial, required this.onSave});

  final Prizes initial;
  final Future<Object?> Function(Prizes prizes) onSave;

  @override
  State<PrizesForm> createState() => _PrizesFormState();
}

class _PrizesFormState extends State<PrizesForm> {
  late final List<TextEditingController> _places = [
    for (var i = 0; i < 3; i++)
      TextEditingController(
        text: i < widget.initial.places.length ? widget.initial.places[i] : '',
      ),
  ];
  late final _fastest = TextEditingController(text: widget.initial.fastest);
  late final _popular = TextEditingController(text: widget.initial.popular);
  late final _sympathy = TextEditingController(text: widget.initial.sympathy);
  late bool _showNow = widget.initial.showNow;
  bool _busy = false;
  bool _failed = false;
  bool _saved = false;

  List<TextEditingController> get _all => [
    ..._places,
    _fastest,
    _popular,
    _sympathy,
  ];

  @override
  void dispose() {
    for (final controller in _all) {
      controller.dispose();
    }
    super.dispose();
  }

  String? _optional(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _failed = false;
      _saved = false;
    });
    try {
      await widget.onSave(
        Prizes(
          // A blank place stays as '' so the later ones keep their rank.
          places: [for (final place in _places) _optional(place) ?? ''],
          fastest: _optional(_fastest),
          popular: _optional(_popular),
          sympathy: _optional(_sympathy),
          showNow: _showNow,
        ),
      );
      _saved = true;
    } on Exception {
      _failed = true;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Widget _field(TextEditingController controller, String label, Key key) =>
      TextField(
        key: key,
        controller: controller,
        maxLength: maxPrizeName,
        decoration: InputDecoration(labelText: label),
        onChanged: (_) => setState(() {}),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tooLong = _all.any(
      (c) => checkText(c.text, max: maxPrizeName) == FieldProblem.tooLong,
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              for (var i = 0; i < 3; i++)
                _field(
                  _places[i],
                  l10n.prizesPlaceLabel(i + 1),
                  Key('prize-place-$i'),
                ),
              _field(
                _fastest,
                l10n.prizesFastestLabel,
                const Key('prize-fastest'),
              ),
              _field(
                _popular,
                l10n.prizesPopularLabel,
                const Key('prize-popular'),
              ),
              _field(
                _sympathy,
                l10n.prizesSympathyLabel,
                const Key('prize-sympathy'),
              ),
              SwitchListTile(
                key: const Key('prize-show-now'),
                contentPadding: EdgeInsets.zero,
                value: _showNow,
                onChanged: (value) => setState(() => _showNow = value),
                title: Text(l10n.prizesShowNow),
                subtitle: Text(l10n.prizesShowNowHint),
              ),
              Text(
                l10n.prizesNote,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (_failed) FormMessage(l10n.genericError),
              if (_saved) FormMessage(l10n.prizesSaved, isError: false),
              FilledButton(
                key: const Key('prize-save'),
                onPressed: _busy || tooLong ? null : _save,
                child: Text(l10n.santaSave),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
