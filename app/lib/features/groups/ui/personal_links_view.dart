import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

typedef PersonalLink = ({String name, String url});

/// Organizer: one-time links for named people, plus who already joined with theirs.
class PersonalLinksView extends StatefulWidget {
  const PersonalLinksView({super.key, required this.groupId});

  final String groupId;

  @override
  State<PersonalLinksView> createState() => _PersonalLinksViewState();
}

class _PersonalLinksViewState extends State<PersonalLinksView> {
  Future<List<({String name, bool used})>>? _existing;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _existing ??= ServicesScope.of(
      context,
    ).groups.personalLinks(widget.groupId);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final groups = ServicesScope.of(context).groups;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.personalLinksTitle),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: singleColumnMaxWidth),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                PersonalLinksForm(
                  onCreate: (names) async {
                    final made = await groups.createPersonalLinks(
                      widget.groupId,
                      names,
                    );
                    setState(
                      () => _existing = groups.personalLinks(widget.groupId),
                    );
                    return made;
                  },
                ),
                const SizedBox(height: 16),
                FutureBuilder(
                  future: _existing,
                  builder: (context, snapshot) {
                    final items = snapshot.data ?? const [];
                    if (items.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return GlassPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 6,
                        children: [
                          Text(
                            l10n.personalLinksMade,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          for (final item in items)
                            Row(
                              children: [
                                Expanded(child: Text(item.name)),
                                Text(
                                  item.used
                                      ? l10n.personalLinkJoined
                                      : l10n.personalLinkWaiting,
                                ),
                              ],
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Names in, links out; services-free so it can be tested alone.
class PersonalLinksForm extends StatefulWidget {
  const PersonalLinksForm({super.key, required this.onCreate});

  final Future<List<PersonalLink>> Function(List<String> names) onCreate;

  @override
  State<PersonalLinksForm> createState() => _PersonalLinksFormState();
}

class _PersonalLinksFormState extends State<PersonalLinksForm> {
  final _names = TextEditingController();
  List<PersonalLink> _made = const [];
  FieldProblem? _problem;
  bool _busy = false;
  bool _failed = false;

  @override
  void dispose() {
    _names.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final names = [
      for (final line in _names.text.split('\n'))
        if (line.trim().isNotEmpty) line.trim(),
    ];
    setState(() {
      _problem = names.isEmpty ? FieldProblem.empty : null;
      _failed = false;
    });
    if (names.isEmpty) {
      return;
    }
    setState(() => _busy = true);
    try {
      final made = await widget.onCreate(names);
      setState(() {
        _made = made;
        _names.clear();
      });
    } on Exception {
      setState(() => _failed = true);
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _copy(BuildContext context, String text) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).copied)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(l10n.personalLinksHint),
          TextField(
            key: const Key('personal-names'),
            controller: _names,
            minLines: 4,
            maxLines: 12,
            decoration: InputDecoration(
              labelText: l10n.personalLinksNames,
              errorText: switch (_problem) {
                final problem? => fieldProblemText(l10n, problem),
                null => null,
              },
            ),
          ),
          if (_failed) FormMessage(l10n.genericError),
          FilledButton(
            key: const Key('personal-create'),
            onPressed: _busy ? null : _create,
            child: Text(l10n.personalLinksCreate),
          ),
          if (_made.isNotEmpty) ...[
            for (final link in _made)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(link.name),
                subtitle: SelectableText(link.url),
                trailing: IconButton(
                  tooltip: l10n.copyInvite,
                  icon: const Icon(Icons.copy),
                  onPressed: () => _copy(context, link.url),
                ),
              ),
            OutlinedButton.icon(
              key: const Key('personal-copy-all'),
              onPressed: () => _copy(
                context,
                _made.map((link) => '${link.name} — ${link.url}').join('\n'),
              ),
              icon: const Icon(Icons.copy_all),
              label: Text(l10n.personalLinksCopyAll),
            ),
            Text(
              l10n.personalLinksOnce,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
