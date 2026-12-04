import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/features/avatars/member_avatar.dart';
import 'package:commandvibe/features/comments/data/comments_models.dart';
import 'package:commandvibe/features/comments/ui/comment_time.dart';
import 'package:commandvibe/features/comments/ui/comments_view_model.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/reports/ui/report_dialogs.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The comments under one photo, live, with the field to add one.
class CommentsSection extends StatefulWidget {
  const CommentsSection({
    super.key,
    required this.groupId,
    required this.dayIndex,
    required this.authorMemberId,
    this.canWrite = true,
    this.canReport = true,
    this.onBlocked,
  });

  final String groupId;
  final int dayIndex;
  final String authorMemberId;

  /// False for an organizer who does not play: they read and delete, but do not write.
  final bool canWrite;

  /// False for the organizer, who moderates instead: deletes comments, removes members.
  final bool canReport;

  /// Called after the viewer blocked someone, so the page can drop their photos too.
  final VoidCallback? onBlocked;

  @override
  State<CommentsSection> createState() => _CommentsSectionState();
}

class _CommentsSectionState extends State<CommentsSection> {
  CommentsViewModel? _viewModel;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel == null) {
      final services = ServicesScope.of(context);
      _viewModel = CommentsViewModel(
        services.comments,
        services.realtime,
        groupId: widget.groupId,
        dayIndex: widget.dayIndex,
        authorMemberId: widget.authorMemberId,
        blocks: services.blocks,
      )..start();
    }
  }

  @override
  void dispose() {
    _viewModel?.dispose();
    super.dispose();
  }

  Future<void> _report(CommentItem item, ComplaintReason reason) async {
    final l10n = AppLocalizations.of(context);
    final sent = await _viewModel!.report(item.id, reason);
    _tell(sent ? l10n.photoReported : l10n.reportFailed);
  }

  Future<void> _block(CommentItem item) async {
    final l10n = AppLocalizations.of(context);
    final blocked = await _viewModel!.block(item.memberId);
    _tell(blocked ? l10n.blockDone(item.displayName) : l10n.blockFailed);
    if (blocked) {
      widget.onBlocked?.call();
    }
  }

  void _tell(String message) {
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = _viewModel!;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) => CommentsLayout(
        title: l10n.commentsTitle,
        list: viewModel.loadFailed && !viewModel.isLoaded
            ? Text(l10n.networkError)
            : CommentsList(
                items: viewModel.items,
                onDelete: viewModel.delete,
                onEdit: viewModel.edit,
                onReport: widget.canReport ? _report : null,
                onBlock: widget.canReport ? _block : null,
              ),
        input: widget.canWrite
            ? CommentInput(
                sending: viewModel.sending,
                error: viewModel.error,
                onSend: viewModel.send,
              )
            : null,
      ),
    );
  }
}

/// What scrolls above the comments when they fill a whole page: the photo and its row of actions.
class CommentsHeader extends InheritedWidget {
  const CommentsHeader({super.key, required this.header, required super.child});

  final Widget header;

  static Widget? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<CommentsHeader>()?.header;

  @override
  bool updateShouldNotify(CommentsHeader oldWidget) =>
      header != oldWidget.header;
}

/// The title, the list and the field of the comments.
///
/// Given a bounded height (a side panel) the list scrolls and the field stays at the bottom; in a page that
/// scrolls as a whole it simply stacks the three.
class CommentsLayout extends StatelessWidget {
  const CommentsLayout({
    super.key,
    required this.title,
    required this.list,
    this.input,
  });

  final String title;
  final Widget list;
  final Widget? input;

  @override
  Widget build(BuildContext context) {
    final heading = Text(title, style: Theme.of(context).textTheme.titleMedium);
    return LayoutBuilder(
      builder: (context, constraints) {
        if (!constraints.hasBoundedHeight) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [heading, list, ?input],
          );
        }
        final above = CommentsHeader.maybeOf(context);
        if (above != null) {
          // A whole page: everything scrolls, the field stays at the bottom and rides up with the keyboard.
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  key: const Key('viewer-scroll'),
                  // The photo runs to the edges; only the words are inset.
                  padding: EdgeInsets.only(
                    top: MediaQuery.paddingOf(context).top,
                    bottom: 16,
                  ),
                  children: [
                    above,
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: heading,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: list,
                    ),
                  ],
                ),
              ),
              if (input != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: input!,
                ),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            heading,
            const SizedBox(height: 8),
            Expanded(child: SingleChildScrollView(child: list)),
            if (input != null) ...[const SizedBox(height: 8), input!],
          ],
        );
      },
    );
  }
}

/// Pure list of comments, oldest first as the server gives them.
class CommentsList extends StatelessWidget {
  const CommentsList({
    super.key,
    required this.items,
    required this.onDelete,
    required this.onEdit,
    this.onReport,
    this.onBlock,
    this.now,
  });

  /// The moment the times are counted from; the clock unless a test fixes it.
  final DateTime? now;

  /// Reports someone else's comment; null where the viewer does not play.
  final Future<void> Function(CommentItem item, ComplaintReason reason)?
  onReport;

  /// Blocks the writer of someone else's comment, once the person confirmed.
  final Future<void> Function(CommentItem item)? onBlock;

  final List<CommentItem> items;
  final void Function(String commentId) onDelete;

  /// Null when the new text was accepted, otherwise why not.
  final Future<CommentError?> Function(String commentId, String text) onEdit;

  String _time(BuildContext context, CommentItem item, AppLocalizations l10n) =>
      commentTimeLabel(
        item.createdAt,
        now ?? DateTime.now(),
        l10n,
        Localizations.localeOf(context).toLanguageTag(),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (items.isEmpty) {
      return Text(l10n.commentsEmpty);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        for (final item in items)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              MemberAvatar(
                displayName: item.displayName,
                avatar: item.avatar,
                size: 30,
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text.rich(
                      TextSpan(
                        text: item.displayName,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                        children: [
                          TextSpan(
                            text: ' · ${_time(context, item, l10n)}',
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(fontWeight: FontWeight.w400),
                          ),
                          if (item.editedAt != null)
                            TextSpan(
                              text: ' · ${l10n.commentEdited}',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(fontWeight: FontWeight.w400),
                            ),
                        ],
                      ),
                    ),
                    Text(item.text),
                  ],
                ),
              ),
              if (item.canEdit ||
                  item.canDelete ||
                  (!item.mine && (onReport != null || onBlock != null)))
                _CommentMenu(
                  item: item,
                  onDelete: onDelete,
                  onEdit: onEdit,
                  onReport: item.mine ? null : onReport,
                  onBlock: item.mine ? null : onBlock,
                ),
            ],
          ),
      ],
    );
  }
}

enum _CommentAction { edit, delete, report, block }

/// The ⋮ of one comment: edit for the writer, delete for the writer and the organizer,
/// report and block for other players.
class _CommentMenu extends StatelessWidget {
  const _CommentMenu({
    required this.item,
    required this.onDelete,
    required this.onEdit,
    required this.onReport,
    required this.onBlock,
  });

  final CommentItem item;
  final void Function(String commentId) onDelete;
  final Future<CommentError?> Function(String commentId, String text) onEdit;
  final Future<void> Function(CommentItem item, ComplaintReason reason)?
  onReport;
  final Future<void> Function(CommentItem item)? onBlock;

  Future<void> _report(BuildContext context, AppLocalizations l10n) async {
    final reason = await askComplaintReason(context, commentReasons(l10n));
    if (reason != null) {
      await onReport?.call(item, reason);
    }
  }

  Future<void> _block(BuildContext context) async {
    if (await confirmBlock(context, item.displayName)) {
      await onBlock?.call(item);
    }
  }

  Future<void> _delete(BuildContext context, AppLocalizations l10n) async {
    if (await confirmDestructive(
      context,
      title: l10n.commentDeleteTitle,
      body: l10n.commentDeleteBody,
      confirmLabel: l10n.commentDelete,
    )) {
      onDelete(item.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PopupMenuButton<_CommentAction>(
      key: Key('comment-menu-${item.id}'),
      tooltip: l10n.commentMenu,
      icon: const Icon(Icons.more_vert),
      onSelected: (action) async {
        switch (action) {
          case _CommentAction.edit:
            await showDialog<void>(
              context: context,
              builder: (_) => _EditCommentDialog(item: item, onEdit: onEdit),
            );
          case _CommentAction.delete:
            await _delete(context, l10n);
          case _CommentAction.report:
            await _report(context, l10n);
          case _CommentAction.block:
            await _block(context);
        }
      },
      itemBuilder: (_) => [
        if (item.canEdit)
          PopupMenuItem(
            key: Key('edit-comment-${item.id}'),
            value: _CommentAction.edit,
            child: Text(l10n.commentEdit),
          ),
        if (item.canDelete)
          PopupMenuItem(
            key: Key('delete-comment-${item.id}'),
            value: _CommentAction.delete,
            child: Text(l10n.commentDeleteShort),
          ),
        if (onReport != null)
          PopupMenuItem(
            key: Key('report-comment-${item.id}'),
            value: _CommentAction.report,
            child: Text(l10n.commentReport),
          ),
        if (onBlock != null)
          PopupMenuItem(
            key: Key('block-writer-${item.id}'),
            value: _CommentAction.block,
            child: Text(l10n.blockMember),
          ),
      ],
    );
  }
}

class _EditCommentDialog extends StatefulWidget {
  const _EditCommentDialog({required this.item, required this.onEdit});

  final CommentItem item;
  final Future<CommentError?> Function(String commentId, String text) onEdit;

  @override
  State<_EditCommentDialog> createState() => _EditCommentDialogState();
}

class _EditCommentDialogState extends State<_EditCommentDialog> {
  late final _controller = TextEditingController(text: widget.item.text);
  CommentError? _error;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    setState(() => _saving = true);
    final error = await widget.onEdit(widget.item.id, _controller.text);
    if (!mounted) {
      return;
    }
    if (error == null || error == CommentError.gone) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _error = error;
      _saving = false;
    });
  }

  String? _errorText(AppLocalizations l10n) => switch (_error) {
    CommentError.empty => l10n.commentEmpty,
    CommentError.tooLong => l10n.commentTooLong,
    CommentError.failed || CommentError.gone => l10n.commentFailed,
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.commentEditTitle),
      content: TextField(
        key: const Key('comment-edit-field'),
        controller: _controller,
        autofocus: true,
        minLines: 1,
        maxLines: 6,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(errorText: _errorText(l10n)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('comment-edit-save'),
          onPressed: _saving ? null : _save,
          child: Text(l10n.commentSave),
        ),
      ],
    );
  }
}

/// The field and send button; clears itself once the text is sent.
class CommentInput extends StatefulWidget {
  const CommentInput({
    super.key,
    required this.sending,
    required this.error,
    required this.onSend,
  });

  final bool sending;
  final CommentError? error;
  final Future<bool> Function(String text) onSend;

  @override
  State<CommentInput> createState() => _CommentInputState();
}

class _CommentInputState extends State<CommentInput> {
  final _controller = TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (widget.sending) {
      return;
    }
    final text = _controller.text;
    if (await widget.onSend(text) && mounted) {
      _controller.clear();
      _focus.unfocus();
    }
  }

  String? _errorText(AppLocalizations l10n) => switch (widget.error) {
    CommentError.empty => l10n.commentEmpty,
    CommentError.tooLong => l10n.commentTooLong,
    CommentError.failed || CommentError.gone => l10n.commentFailed,
    null => null,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // The send button belongs to the field: tapping it must not count as tapping away.
    return TextFieldTapRegion(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Expanded(
            child: TextField(
              controller: _controller,
              focusNode: _focus,
              onTapOutside: (_) => _focus.unfocus(),
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: l10n.commentHint,
                errorText: _errorText(l10n),
              ),
              onSubmitted: (_) => _send(),
            ),
          ),
          IconButton.filled(
            key: const Key('send-comment'),
            tooltip: l10n.commentSend,
            onPressed: widget.sending ? null : _send,
            icon: const Icon(Icons.send),
          ),
        ],
      ),
    );
  }
}
