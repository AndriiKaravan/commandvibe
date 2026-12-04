import 'package:commandvibe/core/ui/page_heading.dart';
import 'dart:async';

import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/adaptive_sheet.dart';
import 'package:commandvibe/features/avatars/member_avatar.dart';
import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/comments/ui/comments_section.dart';
import 'package:commandvibe/features/likes/data/likes_repository.dart';
import 'package:commandvibe/features/likes/ui/like_button.dart';
import 'package:commandvibe/features/likes/ui/likers_sheet.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/photos/data/photos_repository.dart';
import 'package:commandvibe/features/photos/ui/photo_caption.dart';
import 'package:commandvibe/features/photos/ui/photo_pager.dart';
import 'package:commandvibe/features/reports/data/blocks_repository.dart';
import 'package:commandvibe/features/reports/ui/report_dialogs.dart';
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
  BlocksRepository? _blocks;
  List<SubmissionItem> _items = const [];
  bool _failed = false;

  /// "Day 7 · Swap things"; just the day until the calendar says what the task was.
  String? _dayLabel;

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
      _blocks = ServicesScope.of(context).blocks;
      _load();
      unawaited(_loadDayLabel());
    }
  }

  Future<void> _loadDayLabel() async {
    final l10n = AppLocalizations.of(context);
    final language = Localizations.localeOf(context).languageCode;
    final number = widget.dayIndex + 1;
    try {
      final calendar = await ServicesScope.of(
        context,
      ).calendar.calendar(widget.groupId);
      final task = calendar.days
          .where((day) => day.dayIndex == widget.dayIndex)
          .firstOrNull
          ?.task;
      if (mounted) {
        setState(
          () => _dayLabel = task == null
              ? l10n.daySheetTitle(number)
              : l10n.feedDayTask(number, task.title.forLanguage(language)),
        );
      }
    } on ApiException {
      // The day alone is enough for a title.
    } on NetworkException {
      // Same.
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

  /// Blocks the author and leaves: their photos are no longer this person's to see.
  Future<void> _block(SubmissionItem item) async {
    final l10n = AppLocalizations.of(context);
    var blocked = false;
    try {
      await _blocks!.block(widget.groupId, item.memberId);
      blocked = true;
    } on ApiException {
      // Told below.
    } on NetworkException {
      // Same.
    }
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          blocked ? l10n.blockDone(item.displayName) : l10n.blockFailed,
        ),
      ),
    );
    // Opened from a link there is nothing to pop to: read the day again,
    // so the blocked member's photo leaves this screen.
    if (blocked && !await Navigator.of(context).maybePop() && mounted) {
      await _load();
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
      appBar: glassAppBar(
        context,
        title: Text(
          l10n.daySheetTitle(widget.dayIndex + 1),
          style: Theme.of(context).textTheme.titleMedium,
        ),
      ),
      extendBodyBehindAppBar: true,
      body: SafeArea(
        top: false,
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
                onClose: () => Navigator.of(context).maybePop(),
                pageBuilder: (context, item) => PhotoViewerBody(
                  item: item,
                  dayLabel: _dayLabel,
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
                          canReport: item.moderation == null,
                          onBlocked: () => unawaited(_load()),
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
                  onBlock: () => _block(item),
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

class _WithoutTopPadding extends StatelessWidget {
  const _WithoutTopPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      MediaQuery.removePadding(context: context, removeTop: true, child: child);
}

/// From this width the photo and its comments sit side by side.
const _sideBySideWidth = 1024.0;

/// Height the panel needs at normal text before the comments get room.
const _panelFixedHeight = 560.0;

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
    this.dayLabel,
    this.onBlock,
  });

  /// Blocks the author once the person confirmed; null where it is not offered.
  final Future<void> Function()? onBlock;

  /// The author keeps their photo out of the final; null where it is not offered.
  final Future<void> Function(bool hidden)? onHideFromFinal;

  /// "Day 7 · Swap things": the day and its task, under the author's name.
  final String? dayLabel;

  /// Comments under the photo; null where they are not offered. On a phone they fill the page and
  /// draw what is above them (see [CommentsHeader]), so they must be built on [CommentsLayout].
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
    return LayoutBuilder(
      builder: (context, constraints) {
        final sideBySide = constraints.maxWidth >= _sideBySideWidth;
        if (!sideBySide) {
          Widget padded(Widget child) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: child,
          );
          final above = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                child: _header(text),
              ),
              _photo(maxHeight: constraints.maxHeight * 0.65, radius: 0),
              padded(_actionRow(context, l10n)),
              if (_caption() case final caption?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  child: caption,
                ),
              // What the camera and the clock say about the photo sits right under it.
              if (moderation != null)
                padded(Wrap(spacing: 8, children: _facts(l10n, moderation))),
              for (final extra in _extras(l10n)) padded(extra),
              if (_report(context, l10n, moderation) case final report?)
                padded(report),
            ],
          );
          if (item.photoUrl != null && comments != null) {
            return CommentsHeader(header: above, child: comments!);
          }
          return ListView(
            padding: EdgeInsets.only(
              top: MediaQuery.paddingOf(context).top,
              bottom: 16,
            ),
            children: [above],
          );
        }
        final extras = [
          if (moderation != null) ..._facts(l10n, moderation),
          ..._extras(l10n),
        ];
        // The room for the title bar is taken once here; lists inside must not add it again.
        final top = MediaQuery.paddingOf(context).top;
        return Padding(
          padding: EdgeInsets.only(top: top),
          child: _WithoutTopPadding(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Align(
                          alignment: Alignment.topCenter,
                          child: _photo(maxHeight: constraints.maxHeight - 32),
                        ),
                        ..._arrows(context, l10n),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                    child: GlassPanel(
                      key: const Key('viewer-panel'),
                      padding: const EdgeInsets.all(AppSpacing.lg),
                      child: LayoutBuilder(
                        builder: (context, box) {
                          // Fixed parts grow with the text size; below this the
                          // whole panel scrolls instead of squeezing the field.
                          final needed =
                              _panelFixedHeight *
                              MediaQuery.textScalerOf(context).scale(1);
                          final compact = box.maxHeight < needed;
                          final head = [
                            _header(text),
                            const SizedBox(height: AppSpacing.md),
                            _actionRow(context, l10n),
                            ?_caption(),
                            if (extras.isNotEmpty)
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxHeight: compact ? double.infinity : 240,
                                ),
                                child: compact
                                    ? Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: extras,
                                      )
                                    : SingleChildScrollView(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: extras,
                                        ),
                                      ),
                              ),
                            const SizedBox(height: AppSpacing.md),
                          ];
                          final commentsPart =
                              item.photoUrl != null && comments != null
                              ? comments!
                              : const SizedBox.shrink();
                          final report = _report(context, l10n, moderation);
                          if (compact) {
                            return ListView(
                              children: [...head, commentsPart, ?report],
                            );
                          }
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ...head,
                              Expanded(child: commentsPart),
                              ?report,
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// The author's caption, only with the photo in full: under a blurred one it would give the task away.
  Widget? _caption() => switch (item.caption) {
    final caption? when item.photoUrl != null || item.mine => PhotoCaption(
      author: item.displayName,
      caption: caption,
    ),
    _ => null,
  };

  /// The author with the day and its task under the name.
  Widget _header(TextTheme text) => Row(
    children: [
      MemberAvatar(
        displayName: item.displayName,
        avatar: item.avatar,
        size: 40,
      ),
      const SizedBox(width: AppSpacing.sm + 4),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.displayName, style: text.titleMedium),
            if (dayLabel != null) Text(dayLabel!, style: text.bodySmall),
          ],
        ),
      ),
    ],
  );

  /// Arrows to the neighbouring photos at the edges of the photo, where the page has neighbours.
  List<Widget> _arrows(BuildContext context, AppLocalizations l10n) {
    final nav = PagerNavScope.maybeOf(context);
    if (nav == null) {
      return const [];
    }
    return [
      if (nav.hasPrevious)
        Align(
          alignment: Alignment.centerLeft,
          child: IconButton.filledTonal(
            key: const Key('viewer-previous'),
            tooltip: l10n.viewerPrevious,
            onPressed: nav.previous,
            icon: const Icon(Icons.chevron_left),
          ),
        ),
      if (nav.hasNext)
        Align(
          alignment: Alignment.centerRight,
          child: IconButton.filledTonal(
            key: const Key('viewer-next'),
            tooltip: l10n.viewerNext,
            onPressed: nav.next,
            icon: const Icon(Icons.chevron_right),
          ),
        ),
    ];
  }

  /// The photo at its own proportions, never taller than [maxHeight].
  Widget _photo({required double maxHeight, double radius = 20}) {
    final url = item.photoUrl ?? item.blurUrl;
    // A photo the server could not measure still gets a frame.
    final ratio = item.width > 0 && item.height > 0
        ? item.width / item.height
        : 1.0;
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: maxHeight,
          maxWidth: maxHeight * ratio,
        ),
        child: AspectRatio(
          key: const Key('viewer-photo'),
          aspectRatio: ratio,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: InteractiveViewer(
              child: Image.network(
                url.toString(),
                fit: BoxFit.contain,
                // The photo fades in over a calm placeholder instead of popping into an empty frame.
                frameBuilder: (context, child, frame, loadedAtOnce) =>
                    loadedAtOnce
                    ? child
                    : Stack(
                        fit: StackFit.expand,
                        children: [
                          const ColoredBox(
                            key: Key('viewer-photo-placeholder'),
                            color: Colors.black12,
                          ),
                          AnimatedOpacity(
                            opacity: frame == null ? 0 : 1,
                            duration: const Duration(milliseconds: 220),
                            child: child,
                          ),
                        ],
                      ),
                errorBuilder: (context, error, stack) {
                  WidgetsBinding.instance.addPostFrameCallback(
                    (_) => onImageFailed(),
                  );
                  return const ColoredBox(color: Colors.black26);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The like and, for the author, the views on the left; the rest behind "more" on the right.
  Widget _actionRow(BuildContext context, AppLocalizations l10n) {
    final menu = _menu(l10n);
    return Row(
      key: const Key('viewer-actions'),
      children: [
        if (item.photoUrl != null && onLike != null)
          LikeButton(
            key: ValueKey('like-${item.memberId}'),
            likes: item.likes,
            enabled: item.likes.canLike,
            onToggle: onLike!,
            onShowLikers: item.likes.by == null
                ? null
                : () => LikersSheet.show(context, item.likes.by!),
          ),
        if (item.mine && item.views != null) ...[
          const SizedBox(width: AppSpacing.sm),
          Tooltip(
            message: l10n.photoViewedBy(item.views!.count),
            child: TextButton.icon(
              key: const Key('photo-views'),
              onPressed: item.views!.names == null
                  ? null
                  : () => _showViewers(context, item.views!.names!),
              icon: const Icon(Icons.visibility_outlined),
              label: Text('${item.views!.count}'),
            ),
          ),
        ],
        const Spacer(),
        if (menu.isNotEmpty)
          PopupMenuButton<void Function()>(
            key: const Key('photo-more'),
            tooltip: l10n.photoMore,
            onSelected: (run) => run(),
            itemBuilder: (context) => menu,
          ),
      ],
    );
  }

  /// What the author (keeping the photo out of the final) and the organizer (moderating) may do.
  List<PopupMenuEntry<void Function()>> _menu(AppLocalizations l10n) {
    final moderation = item.moderation;
    final source = switch (moderation?.source) {
      'camera' => l10n.photoSourceCamera,
      'gallery' => l10n.photoSourceGallery,
      _ => null,
    };
    return [
      // Information, not an action: where the photo came from.
      if (source != null)
        PopupMenuItem(
          key: const Key('photo-source'),
          enabled: false,
          child: Text(source),
        ),
      if (item.mine && onHideFromFinal != null)
        CheckedPopupMenuItem(
          key: const Key('hide-from-final'),
          checked: item.hideFromFinal,
          value: () => onHideFromFinal!(!item.hideFromFinal),
          child: Text(l10n.photoHideFromFinal),
        ),
      if (moderation != null)
        PopupMenuItem(
          key: const Key('hide-photo'),
          value: () => onHide(!item.isHidden),
          child: Text(item.isHidden ? l10n.photoRestore : l10n.photoHide),
        ),
      if (moderation != null && moderation.openComplaints > 0)
        PopupMenuItem(
          key: const Key('dismiss-complaints'),
          value: () => onDismiss(),
          child: Text(l10n.photoDismiss),
        ),
    ];
  }

  List<Widget> _extras(AppLocalizations l10n) => [
    if (item.isHidden) FormMessage(l10n.photoHiddenBadge),
  ];

  /// "Report" is a quiet button at the very end, for a photo that is not mine and not in moderation.
  Widget? _report(
    BuildContext context,
    AppLocalizations l10n,
    Moderation? moderation,
  ) => moderation == null && !item.mine
      ? Align(
          alignment: AlignmentDirectional.centerStart,
          child: Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                onPressed: () => _askReason(context),
                icon: const Icon(Icons.flag_outlined),
                label: Text(l10n.photoReport),
              ),
              if (onBlock != null)
                TextButton.icon(
                  key: const Key('block-author'),
                  onPressed: () => _block(context),
                  icon: const Icon(Icons.block),
                  label: Text(l10n.blockMember),
                ),
            ],
          ),
        )
      : null;

  Future<void> _block(BuildContext context) async {
    if (await confirmBlock(context, item.displayName)) {
      await onBlock?.call();
    }
  }

  /// What is known about the photo itself, for those who moderate.
  List<Widget> _facts(AppLocalizations l10n, Moderation moderation) => [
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
    if (moderation.openComplaints > 0)
      Text(l10n.photoOpenComplaints(moderation.openComplaints)),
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
    final reason = await askComplaintReason(context, [
      (ComplaintReason.inappropriate, l10n.photoReasonInappropriate),
      (ComplaintReason.notTask, l10n.photoReasonNotTask),
      (ComplaintReason.other, l10n.photoReasonOther),
    ]);
    if (reason != null) {
      await onReport(reason);
    }
  }
}
