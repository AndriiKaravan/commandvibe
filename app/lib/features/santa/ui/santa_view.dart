import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/features/santa/data/santa_models.dart';
import 'package:commandvibe/features/santa/ui/santa_settings_card.dart';
import 'package:commandvibe/features/santa/ui/santa_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:commandvibe/core/ui/status_message.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The group's Secret Santa: sign up with a wishlist, then who you give to, hints and the reveal.
class SantaView extends StatefulWidget {
  const SantaView({super.key, required this.groupId, required this.isOwner});

  final String groupId;

  /// Whether the viewer organizes the group; the server only tells an organizer the names, and nothing at
  /// all while Santa is off, so the role cannot be read from the data.
  final bool isOwner;

  @override
  State<SantaView> createState() => _SantaViewState();
}

class _SantaViewState extends State<SantaView> {
  SantaViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel != null) {
      return;
    }
    final services = ServicesScope.of(context);
    _viewModel = SantaViewModel(
      services.santa,
      services.realtime,
      groupId: widget.groupId,
    )..start();
  }

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.santaTitle),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: singleColumnMaxWidth),
            child: ListenableBuilder(
              listenable: _viewModel!,
              builder: (context, _) =>
                  SantaBody(viewModel: _viewModel!, isOwner: widget.isOwner),
            ),
          ),
        ),
      ),
    );
  }
}

/// The cards for the current state; separate from the screen so it can be tested without services.
class SantaBody extends StatelessWidget {
  const SantaBody({super.key, required this.viewModel, required this.isOwner});

  final SantaViewModel viewModel;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = viewModel.state;
    if (state == null) {
      return viewModel.loadFailed
          ? LoadFailedMessage(onRetry: viewModel.reload)
          : const Center(child: CircularProgressIndicator());
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final card in _cards(context, l10n, state, isOwner))
          Padding(padding: const EdgeInsets.only(bottom: 16), child: card),
      ],
    );
  }

  List<Widget> _cards(
    BuildContext context,
    AppLocalizations l10n,
    SantaState state,
    bool isOwner,
  ) {
    if (!state.enabled) {
      return [
        _Panel(
          children: [Text(isOwner ? l10n.santaOffOwner : l10n.santaOffMember)],
        ),
        if (isOwner) SantaSettingsCard(viewModel: viewModel, state: state),
      ];
    }
    return [
      _SummaryCard(state: state),
      if (viewModel.failure != null) FormMessage(_failureText(l10n)),
      if (state.revealedGiver case final giver?)
        _Panel(children: [Text(l10n.santaRevealed(giver.displayName))]),
      if (state.assignment case final assignment?)
        _AssignmentCard(viewModel: viewModel, assignment: assignment),
      if (state.hintsReceived.isNotEmpty)
        _Panel(
          title: l10n.santaHintsReceived,
          children: [for (final hint in state.hintsReceived) Text('• $hint')],
        ),
      if (!state.drawn) _JoinCard(viewModel: viewModel, state: state),
      if (state.drawn && state.assignment == null && !isOwner)
        _Panel(children: [Text(l10n.santaNotIn)]),
      if (isOwner) ...[
        _Panel(
          title: l10n.santaWho,
          children: [
            Text(l10n.santaParticipants(state.participants)),
            for (final name in state.names!) Text('• $name'),
          ],
        ),
        SantaSettingsCard(viewModel: viewModel, state: state),
        if (!state.drawn) _OwnerActions(viewModel: viewModel),
      ],
    ];
  }

  String _failureText(AppLocalizations l10n) => switch (viewModel.failure!) {
    SantaFailure.tooFew => l10n.santaFailTooFew,
    SantaFailure.alreadyDrawn => l10n.santaFailDrawn,
    SantaFailure.network => l10n.networkError,
    SantaFailure.other => l10n.genericError,
  };
}

class _Panel extends StatelessWidget {
  const _Panel({required this.children, this.title});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => GlassPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (title != null)
          Text(title!, style: Theme.of(context).textTheme.titleMedium),
        ...children,
      ],
    ),
  );
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.state});

  final SantaState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final drawAt = state.drawAt!.toLocal();
    final exchange = state.exchangeDate;
    return _Panel(
      title: l10n.santaTitle,
      children: [
        Text(switch ((state.drawn, state.drawnAt)) {
          (true, final held?) => l10n.santaDrawnAt(
            DateFormat.MMMMd(locale).add_Hm().format(held.toLocal()),
          ),
          (true, null) => l10n.santaDrawnPlain,
          _ => l10n.santaDrawAt(
            DateFormat.MMMMd(locale).add_Hm().format(drawAt),
          ),
        }),
        if (state.budget case final budget?) Text(l10n.santaBudget(budget)),
        if (exchange != null)
          Text(
            l10n.santaExchange(
              DateFormat.MMMMd(locale).format(DateTime.parse(exchange)),
            ),
          ),
        Text(l10n.santaParticipants(state.participants)),
        if (state.tooFew && !state.drawn) FormMessage(l10n.santaTooFew),
      ],
    );
  }
}

class _JoinCard extends StatefulWidget {
  const _JoinCard({required this.viewModel, required this.state});

  final SantaViewModel viewModel;
  final SantaState state;

  @override
  State<_JoinCard> createState() => _JoinCardState();
}

class _JoinCardState extends State<_JoinCard> {
  late final _wishlist = TextEditingController(text: widget.state.myWishlist);

  @override
  void dispose() {
    _wishlist.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = widget.viewModel;
    final joined = widget.state.isParticipant;
    return _Panel(
      children: [
        TextField(
          key: const Key('santa-wishlist'),
          controller: _wishlist,
          maxLength: maxSantaWishlist,
          minLines: 2,
          maxLines: 5,
          decoration: InputDecoration(
            labelText: l10n.santaWishlistLabel,
            errorText: switch (viewModel.wishlistProblem) {
              final problem? => fieldProblemText(
                l10n,
                problem,
                max: maxSantaWishlist,
              ),
              null => null,
            },
          ),
        ),
        AppButton.primary(
          key: const Key('santa-join'),
          label: joined ? l10n.santaSaveWishlist : l10n.santaJoin,
          expand: true,
          onPressed: viewModel.busy
              ? null
              : () => viewModel.join(_wishlist.text),
        ),
        if (joined) ...[
          Text(l10n.santaWaitDraw),
          TextButton(
            key: const Key('santa-leave'),
            onPressed: viewModel.busy ? null : viewModel.leave,
            child: Text(l10n.santaLeave),
          ),
        ],
      ],
    );
  }
}

class _AssignmentCard extends StatefulWidget {
  const _AssignmentCard({required this.viewModel, required this.assignment});

  final SantaViewModel viewModel;
  final SantaAssignment assignment;

  @override
  State<_AssignmentCard> createState() => _AssignmentCardState();
}

class _AssignmentCardState extends State<_AssignmentCard> {
  final _hint = TextEditingController();

  @override
  void dispose() {
    _hint.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (await widget.viewModel.hint(_hint.text)) {
      _hint.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final assignment = widget.assignment;
    final viewModel = widget.viewModel;
    return _Panel(
      title: l10n.santaYouGiveTo(assignment.displayName),
      children: [
        Text(l10n.santaTheirWishlist(assignment.wishlist)),
        Text(l10n.santaHintsSent(assignment.hintsSent.length)),
        for (final hint in assignment.hintsSent) Text('• $hint'),
        if (assignment.hintsSent.length < maxSantaHints) ...[
          TextField(
            key: const Key('santa-hint'),
            controller: _hint,
            maxLength: maxSantaHint,
            decoration: InputDecoration(
              labelText: l10n.santaHintLabel(assignment.displayName),
              errorText: switch (viewModel.hintProblem) {
                final problem? => fieldProblemText(
                  l10n,
                  problem,
                  max: maxSantaHint,
                ),
                null => null,
              },
            ),
          ),
          AppButton.secondary(
            key: const Key('santa-send-hint'),
            label: l10n.santaSendHint,
            expand: true,
            onPressed: viewModel.busy ? null : _send,
          ),
        ],
      ],
    );
  }
}

class _OwnerActions extends StatelessWidget {
  const _OwnerActions({required this.viewModel});

  final SantaViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        AppButton.secondary(
          key: const Key('santa-draw'),
          label: l10n.santaDrawNow,
          onPressed: viewModel.busy
              ? null
              : () async {
                  if (await confirmDestructive(
                    context,
                    title: l10n.santaDrawTitle,
                    body: l10n.santaDrawBody,
                    confirmLabel: l10n.santaDrawNow,
                  )) {
                    await viewModel.draw();
                  }
                },
        ),
        TextButton(
          key: const Key('santa-disable'),
          onPressed: viewModel.busy
              ? null
              : () async {
                  if (await confirmDestructive(
                    context,
                    title: l10n.santaDisableTitle,
                    body: l10n.santaDisableBody,
                    confirmLabel: l10n.santaDisable,
                  )) {
                    await viewModel.disable();
                  }
                },
          child: Text(l10n.santaDisable),
        ),
      ],
    );
  }
}
