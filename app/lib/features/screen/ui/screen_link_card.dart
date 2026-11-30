import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/core/design/tokens.dart';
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
    return AppCard(
      title: l10n.screenTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          Text(l10n.screenHint),
          if (url != null) ...[
            SelectableText(url, key: const Key('screen-url')),
            AppButton.secondary(
              label: l10n.copyInvite,
              icon: Icons.copy,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: url));
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(l10n.copied)));
              },
            ),
          ],
          if (_failed) FormMessage(l10n.genericError),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              AppButton.primary(
                key: const Key('screen-issue'),
                label: url == null ? l10n.screenCreate : l10n.screenNew,
                onPressed: _busy
                    ? null
                    : () => _run(() => repository.issue(widget.groupId)),
              ),
              if (url != null)
                AppButton.tertiary(
                  key: const Key('screen-off'),
                  label: l10n.screenOff,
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
                ),
            ],
          ),
        ],
      ),
    );
  }
}
