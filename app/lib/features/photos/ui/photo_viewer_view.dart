import 'dart:async';

import 'package:commandvibe/core/ui/adaptive_sheet.dart';
import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/comments/ui/comments_section.dart';
import 'package:commandvibe/features/likes/data/likes_repository.dart';
import 'package:commandvibe/features/likes/ui/like_button.dart';
import 'package:commandvibe/features/likes/ui/likers_sheet.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/photos/data/photos_repository.dart';
import 'package:commandvibe/features/photos/ui/photo_pager.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// One photo on the whole screen; members can report it, the organizer can hide it.
class PhotoViewerView extends StatefulWidget {
  const PhotoViewerView({
    super.key,
    required this.groupId,
    required this.dayIndex,
    required this.memberId,
  });

  final String groupId;
  final int dayIndex;
  final String memberId;

  @override
  State<PhotoViewerView> createState() => _PhotoViewerViewState();
}

/// Tells the server, once per photo, that the viewer looked at someone else's photo in full.
class ViewRecorder {
  ViewRecorder(
    this._repository, {
    required this.groupId,
    required this.dayIndex,
  });

  final PhotosRepository _repository;
  final String groupId;
  final int dayIndex;
  final Set<String> _sent = {};

  Future<void> seen(SubmissionItem item) async {
    if (item.mine || item.photoUrl == null || !_sent.add(item.memberId)) {
      return;
    }
    try {
      await _repository.recordView(groupId, dayIndex, item.memberId);
    } on ApiException {
      // A view is only a counter: a lost one is not worth bothering the person.
    } on NetworkException {
      // Same.
    }
  }
}

class _PhotoViewerViewState extends State<PhotoViewerView> {
  PhotosRepository? _repository;
  ViewRecorder? _views;
  LikesRepository? _repositoryLikes;
  List<SubmissionItem> _items = const [];
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repository == null) {
      _repository = ServicesScope.of(context).photoSubmissions;
      _views = ViewRecorder(
        _repository!,
        groupId: widget.groupId,
        dayIndex: widget.dayIndex,
      );
      _repositoryLikes = ServicesScope.of(context).likes;
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final day = await _repository!.day(widget.groupId, widget.dayIndex);
      final all = [if (day.mine != null) day.mine!, ...day.items];
      final found = all.any((item) => item.memberId == widget.memberId);
      if (mounted) {
        setState(() {
          _items = all;
          _failed = !found;
        });
      }
      for (final item in all.where(
        (item) => item.memberId == widget.memberId,
      )) {
        unawaited(_views!.seen(item));
      }
    } on ApiException {
      if (mounted) {
        setState(() => _failed = true);
      }
    } on NetworkException {
      if (mounted) {
        setState(() => _failed = true);
      }
    }
  }

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on ApiException {
      // The list below is reloaded anyway; a refused action just shows the current state.
    } on NetworkException {
      // Same: nothing changed on the server.
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: SafeArea(
        child: _items.isEmpty || _failed
            ? Center(
                child: _failed
                    ? Text(l10n.photoViewerFailed)
                    : const CircularProgressIndicator(),
              )
            : PhotoPager(
                items: _items,
                initialMemberId: widget.memberId,
                onPageChanged: (item) => unawaited(_views!.seen(item)),
                pageBuilder: (context, item) => PhotoViewerBody(
                  item: item,
                  onImageFailed: _load,
                  comments: item.photoUrl == null
                      ? null
                      : CommentsSection(
                          key: ValueKey(
                            'comments-${widget.dayIndex}-${item.memberId}',
                          ),
                          groupId: widget.groupId,
                          dayIndex: widget.dayIndex,
                          authorMemberId: item.memberId,
                        ),
                  onHideFromFinal: (hidden) => _run(
                    () => _repository!.setHideFromFinal(
                      widget.groupId,
                      widget.dayIndex,
                      hidden,
                    ),
                  ),
                  onLike: (liked) => _repositoryLikes!.setLiked(
                    widget.groupId,
                    widget.dayIndex,
                    item.memberId,
                    liked,
                  ),
                  onReport: (reason) async {
                    await _run(
                      () => _repository!.complain(
                        widget.groupId,
                        widget.dayIndex,
                        item.memberId,
                        reason,
                      ),
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.photoReported)),
                      );
                    }
                  },
                  onHide: (hidden) => _run(
                    () => _repository!.setHidden(
                      widget.groupId,
                      widget.dayIndex,
                      item.memberId,
                      hidden,
                    ),
                  ),
                  onDismiss: () => _run(
                    () => _repository!.dismiss(
                      widget.groupId,
                      widget.dayIndex,
                      item.memberId,
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

/// The photo and what can be done with it; pure presentation.
class PhotoViewerBody extends StatelessWidget {
  const PhotoViewerBody({
    super.key,
    required this.item,
    required this.onReport,
    required this.onHide,
    required this.onDismiss,
    required this.onImageFailed,
    this.onLike,
    this.comments,
    this.onHideFromFinal,
  });

  /// The author keeps their photo out of the final; null where it is not offered.
  final Future<void> Function(bool hidden)? onHideFromFinal;

  /// Comments under the photo; null where they are not offered.
  final Widget? comments;

  /// Gives or takes back my like; null where likes are not offered.
  final Future<void> Function(bool liked)? onLike;

  final SubmissionItem item;
  final Future<void> Function(ComplaintReason reason) onReport;
  final Future<void> Function(bool hidden) onHide;
  final Future<void> Function() onDismiss;
  final VoidCallback onImageFailed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final moderation = item.moderation;
    final url = item.photoUrl ?? item.blurUrl;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: InteractiveViewer(
            child: Image.network(
              url.toString(),
              fit: BoxFit.contain,
              errorBuilder: (context, error, stack) {
                WidgetsBinding.instance.addPostFrameCallback(
                  (_) => onImageFailed(),
                );
                return const SizedBox(
                  height: 240,
                  child: ColoredBox(color: Colors.black26),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(item.displayName, style: text.titleMedium),
        if (item.photoUrl != null && onLike != null)
          Align(
            alignment: Alignment.centerLeft,
            child: LikeButton(
              key: ValueKey('like-${item.memberId}'),
              likes: item.likes,
              enabled: item.likes.canLike,
              onToggle: onLike!,
              onShowLikers: item.likes.by == null
                  ? null
                  : () => LikersSheet.show(context, item.likes.by!),
            ),
          ),
        if (item.mine && item.views != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('photo-views'),
              onPressed: item.views!.names == null
                  ? null
                  : () => _showViewers(context, item.views!.names!),
              icon: const Icon(Icons.visibility_outlined),
              label: Text(
                l10n.photoViews(item.views!.count, item.views!.total),
              ),
            ),
          ),
        if (item.mine && onHideFromFinal != null)
          SwitchListTile(
            key: const Key('hide-from-final'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.photoHideFromFinal),
            subtitle: Text(l10n.photoHideFromFinalHint),
            value: item.hideFromFinal,
            onChanged: onHideFromFinal,
          ),
        if (item.isHidden) FormMessage(l10n.photoHiddenBadge),
        if (item.photoUrl != null && comments != null) ...[
          const SizedBox(height: 12),
          comments!,
        ],
        if (moderation != null) ..._moderation(context, l10n, moderation),
        if (moderation == null && !item.mine)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _askReason(context),
              icon: const Icon(Icons.flag_outlined),
              label: Text(l10n.photoReport),
            ),
          ),
      ],
    );
  }

  List<Widget> _moderation(
    BuildContext context,
    AppLocalizations l10n,
    Moderation moderation,
  ) => [
    if (moderation.offRule)
      Chip(
        avatar: const Icon(Icons.no_photography_outlined),
        label: Text(l10n.photoOffRule),
      ),
    if (moderation.takenBefore)
      Chip(
        avatar: const Icon(Icons.history),
        label: Text(l10n.photoTakenEarlier),
      ),
    if (moderation.source == 'camera')
      Text(l10n.photoSourceCamera)
    else if (moderation.source == 'gallery')
      Text(l10n.photoSourceGallery),
    if (moderation.openComplaints > 0)
      Text(l10n.photoOpenComplaints(moderation.openComplaints)),
    Wrap(
      spacing: 8,
      children: [
        FilledButton(
          key: const Key('hide-photo'),
          onPressed: () => onHide(!item.isHidden),
          child: Text(item.isHidden ? l10n.photoRestore : l10n.photoHide),
        ),
        if (moderation.openComplaints > 0)
          OutlinedButton(
            key: const Key('dismiss-complaints'),
            onPressed: onDismiss,
            child: Text(l10n.photoDismiss),
          ),
      ],
    ),
  ];

  Future<void> _showViewers(BuildContext context, List<String> names) =>
      showAdaptiveSheet<void>(
        context,
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [for (final name in names) ListTile(title: Text(name))],
          ),
        ),
      );

  Future<void> _askReason(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final reason = await showAdaptiveSheet<ComplaintReason>(
      context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (value, label) in [
              (ComplaintReason.inappropriate, l10n.photoReasonInappropriate),
              (ComplaintReason.notTask, l10n.photoReasonNotTask),
              (ComplaintReason.other, l10n.photoReasonOther),
            ])
              ListTile(
                title: Text(label),
                onTap: () => Navigator.of(context).pop(value),
              ),
          ],
        ),
      ),
    );
    if (reason != null) {
      await onReport(reason);
    }
  }
}
