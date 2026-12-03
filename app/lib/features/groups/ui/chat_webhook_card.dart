import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/features/groups/data/chat_webhook_repository.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Organizer: the game's news in the team's Slack or Teams channel, through an incoming webhook.
class ChatWebhookCard extends StatefulWidget {
  const ChatWebhookCard({super.key, required this.groupId, this.repository});

  final String groupId;

  /// Taken from the services when null.
  final ChatWebhookRepository? repository;

  @override
  State<ChatWebhookCard> createState() => _ChatWebhookCardState();
}

class _ChatWebhookCardState extends State<ChatWebhookCard> {
  final _url = TextEditingController();
  ChatWebhookRepository? _repository;

  /// Null until loaded, and for good when the server has the feature off.
  ChatWebhookState? _state;
  bool _loaded = false;
  bool _editing = false;
  bool _busy = false;
  WebhookKind _kind = WebhookKind.slack;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repository != null) {
      return;
    }
    _repository = widget.repository ?? ServicesScope.of(context).chatWebhooks;
    _load();
  }

  Future<void> _load() async {
    ChatWebhookState? state;
    try {
      state = await _repository!.load(widget.groupId);
    } on Exception {
      // The card is a convenience; without it the panel still works.
      state = null;
    }
    if (mounted) {
      setState(() {
        _state = state;
        _loaded = true;
      });
    }
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final state = await _repository!.save(
        widget.groupId,
        _kind,
        _url.text.trim(),
      );
      _url.clear();
      _set(() {
        _state = state;
        _editing = false;
      });
    } on ChatWebhookRefused catch (refused) {
      _set(() => _error = refused.code ?? '');
    } on Exception {
      _set(() => _error = '');
    }
  }

  Future<void> _test(AppLocalizations l10n) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    var sent = true;
    try {
      await _repository!.sendTest(widget.groupId);
    } on Exception {
      sent = false;
    }
    _set(() {});
    messenger.showSnackBar(
      SnackBar(
        content: Text(sent ? l10n.webhookTestSent : l10n.webhookTestFailed),
      ),
    );
  }

  Future<void> _remove(AppLocalizations l10n) async {
    if (!await confirmDestructive(
      context,
      title: l10n.webhookRemoveTitle,
      body: l10n.webhookRemoveBody,
      confirmLabel: l10n.webhookRemove,
    )) {
      return;
    }
    setState(() => _busy = true);
    try {
      await _repository!.remove(widget.groupId);
      _set(() => _state = const ChatWebhookState());
    } on Exception {
      _set(() => _error = '');
    }
  }

  void _set(VoidCallback change) {
    if (mounted) {
      setState(() {
        change();
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = _state;
    if (!_loaded || state == null) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final kind = state.kind;
    return AppCard(
      key: const Key('chat-webhook-card'),
      title: l10n.webhookTitle,
      subtitle: l10n.webhookSubtitle,
      child: kind == null || _editing
          ? _form(l10n)
          : _connected(l10n, kind, state.hint ?? ''),
    );
  }

  Widget _connected(AppLocalizations l10n, WebhookKind kind, String hint) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          Text('${_name(l10n, kind)} · $hint', key: const Key('webhook-hint')),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              OutlinedButton.icon(
                key: const Key('webhook-test'),
                onPressed: _busy ? null : () => _test(l10n),
                icon: const Icon(Icons.send_outlined),
                label: Text(l10n.webhookTest),
              ),
              TextButton(
                key: const Key('webhook-change'),
                onPressed: _busy
                    ? null
                    : () => setState(() {
                        _editing = true;
                        _kind = kind;
                      }),
                child: Text(l10n.webhookChange),
              ),
              TextButton(
                key: const Key('webhook-remove'),
                onPressed: _busy ? null : () => _remove(l10n),
                child: Text(l10n.webhookRemove),
              ),
            ],
          ),
        ],
      );

  Widget _form(AppLocalizations l10n) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: AppSpacing.md,
    children: [
      SegmentedButton<WebhookKind>(
        segments: [
          for (final kind in WebhookKind.values)
            ButtonSegment(value: kind, label: Text(_name(l10n, kind))),
        ],
        selected: {_kind},
        onSelectionChanged: (choice) => setState(() {
          _kind = choice.first;
          _error = null;
        }),
      ),
      Text(
        _kind == WebhookKind.slack
            ? l10n.webhookHowSlack
            : l10n.webhookHowTeams,
      ),
      TextField(
        key: const Key('webhook-url'),
        controller: _url,
        keyboardType: TextInputType.url,
        autocorrect: false,
        enableSuggestions: false,
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
        decoration: InputDecoration(
          labelText: l10n.webhookUrlLabel,
          errorText: _errorText(l10n),
          errorMaxLines: 3,
        ),
      ),
      Wrap(
        spacing: AppSpacing.sm,
        children: [
          FilledButton(
            key: const Key('webhook-save'),
            onPressed: _busy ? null : _save,
            child: Text(l10n.webhookSave),
          ),
          if (_editing)
            TextButton(
              onPressed: () => setState(() {
                _editing = false;
                _error = null;
                _url.clear();
              }),
              child: Text(l10n.cancel),
            ),
        ],
      ),
    ],
  );

  String? _errorText(AppLocalizations l10n) => switch (_error) {
    null => null,
    'invalid_webhook_url' => l10n.webhookErrInvalid,
    'wrong_kind' => l10n.webhookErrWrongKind,
    _ => l10n.networkError,
  };

  String _name(AppLocalizations l10n, WebhookKind kind) => switch (kind) {
    WebhookKind.slack => 'Slack',
    WebhookKind.teams => 'Microsoft Teams',
  };
}
