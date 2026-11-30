import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/features/santa/data/santa_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Secret Santa in a card: where the game stands and the way into it.
class SantaSummaryCard extends StatefulWidget {
  const SantaSummaryCard({super.key, required this.groupId});

  final String groupId;

  @override
  State<SantaSummaryCard> createState() => _SantaSummaryCardState();
}

class _SantaSummaryCardState extends State<SantaSummaryCard> {
  Future<SantaState?>? _state;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _state ??= _load();
  }

  /// The summary is an extra: when the read fails the card still opens the page.
  Future<SantaState?> _load() async {
    try {
      return await ServicesScope.of(context).santa.load(widget.groupId);
    } on Exception {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<SantaState?>(
    future: _state,
    builder: (context, snapshot) => SantaSummaryBody(
      state: snapshot.data,
      onOpen: () => context.push('/g/${widget.groupId}/santa'),
    ),
  );
}

/// The card itself, for any known [state] or none.
class SantaSummaryBody extends StatelessWidget {
  const SantaSummaryBody({
    super.key,
    required this.state,
    required this.onOpen,
  });

  final SantaState? state;
  final VoidCallback onOpen;

  String? _status(AppLocalizations l10n, BuildContext context) {
    final current = state;
    if (current == null) {
      return null;
    }
    if (!current.enabled) {
      return l10n.santaSummaryOff;
    }
    if (current.drawn) {
      return l10n.santaSummaryDone;
    }
    final drawAt = current.drawAt;
    if (drawAt != null) {
      return l10n.santaSummaryDraw(
        MaterialLocalizations.of(context).formatMediumDate(drawAt.toLocal()),
      );
    }
    return l10n.santaSummaryOpen(current.participants);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = _status(l10n, context);
    return AppCard(
      title: l10n.santaTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.sm,
        children: [
          if (status != null)
            Text(
              status,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.glass.textSecondary,
              ),
            ),
          AppButton.secondary(
            key: const Key('open-santa'),
            label: l10n.santaOpen,
            icon: Icons.card_giftcard,
            onPressed: onOpen,
          ),
        ],
      ),
    );
  }
}
