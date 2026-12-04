import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/photos/ui/complaints_view_model.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The organizer's list of what members reported: photos, comments and blocks.
class ComplaintsView extends StatefulWidget {
  const ComplaintsView({super.key, required this.groupId});

  final String groupId;

  @override
  State<ComplaintsView> createState() => _ComplaintsViewState();
}

class _ComplaintsViewState extends State<ComplaintsView> {
  ComplaintsViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel == null) {
      final services = ServicesScope.of(context);
      _viewModel = ComplaintsViewModel(
        services.photoSubmissions,
        services.realtime,
        groupId: widget.groupId,
        comments: services.comments,
        groups: services.groups,
      )..start();
    }
  }

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = _viewModel!;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.complaintsTitle),
        backgroundColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ComplaintsBody(
              viewModel: viewModel,
              groupId: widget.groupId,
            ),
          ),
        ),
      ),
    );
  }
}

/// What waits for the organizer, by kind: photos, comments, blocked members.
class ComplaintsBody extends StatelessWidget {
  const ComplaintsBody({
    super.key,
    required this.viewModel,
    required this.groupId,
  });

  final ComplaintsViewModel viewModel;
  final String groupId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        if (!viewModel.loaded) {
          return Center(
            child: viewModel.loadFailed
                ? FormMessage(l10n.networkError)
                : const CircularProgressIndicator(),
          );
        }
        final queue = viewModel.queue;
        if (queue.isEmpty) {
          return Center(child: Text(l10n.complaintsEmpty));
        }
        final heading = Theme.of(context).textTheme.titleSmall;
        Widget spaced(Widget child) =>
            Padding(padding: const EdgeInsets.only(bottom: 12), child: child);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (queue.photos.isNotEmpty) ...[
              spaced(Text(l10n.complaintsPhotos, style: heading)),
              for (final item in queue.photos)
                spaced(
                  _ComplaintTile(
                    item: item,
                    groupId: groupId,
                    viewModel: viewModel,
                  ),
                ),
            ],
            if (queue.comments.isNotEmpty) ...[
              spaced(Text(l10n.complaintsComments, style: heading)),
              for (final item in queue.comments)
                spaced(
                  _CommentReportTile(
                    item: item,
                    groupId: groupId,
                    viewModel: viewModel,
                  ),
                ),
            ],
            if (queue.members.isNotEmpty) ...[
              spaced(Text(l10n.complaintsMembers, style: heading)),
              for (final item in queue.members)
                spaced(_MemberReportTile(item: item, viewModel: viewModel)),
            ],
          ],
        );
      },
    );
  }
}

class _CommentReportTile extends StatelessWidget {
  const _CommentReportTile({
    required this.item,
    required this.groupId,
    required this.viewModel,
  });

  final CommentReportItem item;
  final String groupId;
  final ComplaintsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(
            '${item.displayName} · ${l10n.complaintsDay(item.dayIndex + 1)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(item.text),
          Text(
            l10n.complaintsReportedBy(
              item.reporters.map((r) => r.displayName).join(', '),
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => context.push(
                  '/g/$groupId/photo/${item.dayIndex}/${item.photoAuthorId}',
                ),
                child: Text(l10n.photoOpen),
              ),
              FilledButton(
                key: Key('delete-reported-${item.commentId}'),
                onPressed: () async {
                  if (await confirmDestructive(
                    context,
                    title: l10n.commentDeleteTitle,
                    body: l10n.commentDeleteBody,
                    confirmLabel: l10n.commentDelete,
                  )) {
                    await viewModel.deleteComment(item);
                  }
                },
                child: Text(l10n.commentDeleteShort),
              ),
              TextButton(
                onPressed: () => viewModel.dismissComment(item),
                child: Text(l10n.photoDismiss),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MemberReportTile extends StatelessWidget {
  const _MemberReportTile({required this.item, required this.viewModel});

  final MemberReportItem item;
  final ComplaintsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(
            item.displayName,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            l10n.complaintsBlockedBy(
              item.reporters.map((r) => r.displayName).join(', '),
            ),
          ),
          Wrap(
            spacing: 8,
            children: [
              FilledButton(
                key: Key('remove-blocked-${item.memberId}'),
                onPressed: () async {
                  if (await confirmDestructive(
                    context,
                    title: l10n.memberRemoveTitle(item.displayName),
                    body: l10n.memberRemoveBody,
                    confirmLabel: l10n.memberRemoveConfirm,
                  )) {
                    await viewModel.removeMember(item);
                  }
                },
                child: Text(l10n.memberRemoveConfirm),
              ),
              TextButton(
                onPressed: () => viewModel.dismissMember(item),
                child: Text(l10n.photoDismiss),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ComplaintTile extends StatelessWidget {
  const _ComplaintTile({
    required this.item,
    required this.groupId,
    required this.viewModel,
  });

  final ComplaintItem item;
  final String groupId;
  final ComplaintsViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Text(
            '${item.displayName} · ${l10n.complaintsDay(item.dayIndex + 1)}',
            style: text.titleMedium,
          ),
          Text(l10n.photoOpenComplaints(item.count)),
          Text(item.complainers.map((c) => c.displayName).join(', ')),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => context.push(
                  '/g/$groupId/photo/${item.dayIndex}/${item.memberId}',
                ),
                child: Text(l10n.photoOpen),
              ),
              if (!item.hidden)
                FilledButton(
                  onPressed: () async {
                    if (await confirmDestructive(
                      context,
                      title: l10n.photoHideTitle,
                      body: l10n.photoHideBody,
                      confirmLabel: l10n.photoHideConfirm,
                    )) {
                      await viewModel.hide(item);
                    }
                  },
                  child: Text(l10n.photoHide),
                ),
              TextButton(
                onPressed: () => viewModel.dismiss(item),
                child: Text(l10n.photoDismiss),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Reports (N)" on the group home; follows the organizer topic so the count stays current.
class ComplaintsButton extends StatefulWidget {
  const ComplaintsButton({super.key, required this.groupId});

  final String groupId;

  @override
  State<ComplaintsButton> createState() => _ComplaintsButtonState();
}

class _ComplaintsButtonState extends State<ComplaintsButton> {
  ComplaintsViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel == null) {
      final services = ServicesScope.of(context);
      _viewModel = ComplaintsViewModel(
        services.photoSubmissions,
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
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _viewModel!,
      builder: (context, _) => OutlinedButton.icon(
        key: const Key('open-complaints'),
        onPressed: () => context.push('/g/${widget.groupId}/complaints'),
        icon: const Icon(Icons.flag_outlined),
        label: Text(l10n.complaintsButton(_viewModel!.count)),
      ),
    );
  }
}
