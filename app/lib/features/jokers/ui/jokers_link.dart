import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/features/jokers/ui/jokers_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// "Jokers: n" under the day's task; the card itself, with its ways to spend one, lives under Rating.
class JokersLink extends StatefulWidget {
  const JokersLink({super.key, required this.groupId, required this.onOpen});

  final String groupId;
  final VoidCallback onOpen;

  @override
  State<JokersLink> createState() => _JokersLinkState();
}

class _JokersLinkState extends State<JokersLink> {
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

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _viewModel!,
    builder: (context, _) =>
        JokersLinkBody(viewModel: _viewModel!, onOpen: widget.onOpen),
  );
}

/// Nothing while there are no jokers to speak of: an organizer who does not play has none.
class JokersLinkBody extends StatelessWidget {
  const JokersLinkBody({
    super.key,
    required this.viewModel,
    required this.onOpen,
  });

  final JokersViewModel viewModel;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final jokers = viewModel.jokers;
    if (jokers == null) {
      return const SizedBox.shrink();
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        key: const Key('jokers-link'),
        onPressed: onOpen,
        icon: const Icon(Icons.arrow_forward),
        iconAlignment: IconAlignment.end,
        label: Text(AppLocalizations.of(context).jokersTitle(jokers.available)),
      ),
    );
  }
}
