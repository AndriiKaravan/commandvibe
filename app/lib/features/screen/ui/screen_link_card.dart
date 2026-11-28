import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Organizer: the read-only link for a TV or projector at the meeting.
class ScreenLinkCard extends StatefulWidget {
  const ScreenLinkCard({super.key, required this.groupId});

  final String groupId;

  @override
  State<ScreenLinkCard> createState() => _ScreenLinkCardState();
}

class _ScreenLinkCardState extends State<ScreenLinkCard> {
  String? _url;
  bool _busy = false;
  bool _failed = false;

  Future<void> _run(Future<String?> Function() action) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final url = await action();
      if (mounted) {
        setState(() => _url = url);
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
    final repository = ServicesScope.of(context).screen;
    final url = _url;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(
            l10n.screenTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(l10n.screenHint),
          if (url != null) ...[
            SelectableText(url, key: const Key('screen-url')),
            OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: url));
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(l10n.copied)));
              },
              icon: const Icon(Icons.copy),
              label: Text(l10n.copyInvite),
            ),
          ],
          if (_failed) FormMessage(l10n.genericError),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.tonal(
                key: const Key('screen-issue'),
                onPressed: _busy
                    ? null
                    : () => _run(() => repository.issue(widget.groupId)),
                child: Text(url == null ? l10n.screenCreate : l10n.screenNew),
              ),
              if (url != null)
                TextButton(
                  key: const Key('screen-off'),
                  onPressed: _busy
                      ? null
                      : () async {
                          if (await confirmDestructive(
                            context,
                            title: l10n.screenOff,
                            body: l10n.screenHint,
                            confirmLabel: l10n.screenOff,
                          )) {
                            await _run(() async {
                              await repository.revoke(widget.groupId);
                              return null;
                            });
                          }
                        },
                  child: Text(l10n.screenOff),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
