import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/adaptive_sheet.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/jokers/data/jokers_models.dart';
import 'package:commandvibe/features/jokers/ui/jokers_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The player's jokers on the Today tab; wires the view model to the services.
class JokersCard extends StatefulWidget {
  const JokersCard({super.key, required this.groupId});

  final String groupId;

  @override
  State<JokersCard> createState() => _JokersCardState();
}

class _JokersCardState extends State<JokersCard>
    with AutomaticKeepAliveClientMixin<JokersCard> {
  JokersViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel == null) {
      final services = ServicesScope.of(context);
      _viewModel = JokersViewModel(
        services.jokers,
        services.standings,
        services.realtime,
        groupId: widget.groupId,
      )..start();
    }
  }

  /// The tab is one list: without this a card scrolled out of it is rebuilt and reloaded on the way back.
  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return JokersCardBody(viewModel: _viewModel!);
  }
}

/// Balance, the run to the next joker and today's ways to spend one.
class JokersCardBody extends StatelessWidget {
  const JokersCardBody({super.key, required this.viewModel});

  final JokersViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final jokers = viewModel.jokers;
        if (jokers == null) {
          return const SizedBox.shrink();
        }
        return GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 10,
            children: [
              Text(l10n.jokersTitle(jokers.available), style: text.labelLarge),
              Text(l10n.jokersNext(jokers.nextIn)),
              if (jokers.today?.used case final used?)
                Text(
                  used == JokerKind.skip
                      ? l10n.jokerSkipped
                      : l10n.jokerDoubled,
                ),
              if (jokers.available > 0)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (jokers.canSkip)
                      OutlinedButton.icon(
                        key: const Key('joker-skip'),
                        onPressed: () => viewModel.use(JokerKind.skip),
                        icon: const Icon(Icons.skip_next),
                        label: Text(l10n.jokerSkip),
                      ),
                    if (jokers.canDouble)
                      OutlinedButton.icon(
                        key: const Key('joker-double'),
                        onPressed: () => viewModel.use(JokerKind.double),
                        icon: const Icon(Icons.exposure_plus_2),
                        label: Text(l10n.jokerDouble),
                      ),
                    OutlinedButton.icon(
                      key: const Key('joker-gift'),
                      onPressed: () => _gift(context),
                      icon: const Icon(Icons.card_giftcard),
                      label: Text(l10n.jokerGift),
                    ),
                  ],
                ),
              if (viewModel.message case final message?)
                FormMessage(switch (message) {
                  JokersMessage.none => l10n.jokerNone,
                  JokersMessage.usedToday => l10n.jokerUsedToday,
                  JokersMessage.alreadyDone => l10n.jokerAlreadyDone,
                  JokersMessage.failed => l10n.genericError,
                }),
            ],
          ),
        );
      },
    );
  }

  Future<void> _gift(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final receivers = await viewModel.giftReceivers();
    if (!context.mounted) {
      return;
    }
    final memberId = await showAdaptiveSheet<String>(
      context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.jokerGiftTitle,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final item in receivers)
                    ListTile(
                      title: Text(item.displayName),
                      onTap: () => Navigator.pop(context, item.memberId),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (memberId != null) {
      await viewModel.gift(memberId);
    }
  }
}
