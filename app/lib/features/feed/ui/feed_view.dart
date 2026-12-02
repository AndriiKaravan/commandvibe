import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/feed/data/feed_models.dart';
import 'package:commandvibe/core/ui/status_message.dart';
import 'package:commandvibe/features/feed/ui/feed_card.dart';
import 'package:commandvibe/features/feed/ui/feed_empty_state.dart';
import 'package:commandvibe/features/feed/ui/feed_filter_menu.dart';
import 'package:commandvibe/features/feed/ui/feed_grid.dart';
import 'package:commandvibe/features/feed/ui/feed_view_model.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/groups/ui/group_notices.dart';
import 'package:commandvibe/features/notifications/ui/group_bell.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:commandvibe/core/ui/page_heading.dart';
import 'package:commandvibe/core/ui/shell_chrome.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The "Feed" tab: everyone's photos, newest first, as in a photo app.
class FeedView extends StatefulWidget {
  const FeedView({super.key, required this.groupId});

  final String groupId;

  @override
  State<FeedView> createState() => _FeedViewState();
}

class _FeedViewState extends State<FeedView> {
  final _scroll = ScrollController();
  FeedViewModel? _viewModel;
  List<GroupMember> _members = const [];
  List<int> _days = const [];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_viewModel != null) {
      return;
    }
    final services = ServicesScope.of(context);
    _viewModel = FeedViewModel(
      services.feed,
      services.realtime,
      groupId: widget.groupId,
    )..start();
    _loadChoices(services);
  }

  /// The filter menus are a convenience; if they cannot load, the feed still works.
  Future<void> _loadChoices(AppServices services) async {
    try {
      final members = await services.groups.members(widget.groupId);
      final calendar = await services.calendar.calendar(widget.groupId);
      if (!mounted) {
        return;
      }
      setState(() {
        _members = members.where((m) => !m.isPending).toList();
        _days = [
          for (final day in calendar.days)
            if (day.state == DayState.open) day.dayIndex,
        ];
      });
    } on Exception {
      // Leave the menus empty.
    }
  }

  void _onScroll() {
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 400) {
      _viewModel?.loadMore();
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final viewModel = _viewModel!;
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final menu = FeedFilterMenu(
          filter: viewModel.filter,
          days: _days,
          members: _members,
          onChanged: viewModel.setFilter,
        );
        final bar = pageAppBar(
          context,
          title: l10n.tabFeed,
          actions: [const GroupBell(), menu],
        );
        return Scaffold(
          appBar: bar,
          extendBodyBehindAppBar: bar != null,
          body: SafeArea(
            top: bar == null,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final columns = feedColumnsFor(constraints.maxWidth);
                final top = bar == null
                    ? 0.0
                    : MediaQuery.paddingOf(context).top;
                final above = <Widget>[
                  if (ShellChrome.hasTopBarOf(context))
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Row(
                        children: [
                          Expanded(child: PageHeading(l10n.tabFeed)),
                          menu,
                        ],
                      ),
                    ),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: GroupNotices(),
                  ),
                  ActiveFilterChip(
                    filter: viewModel.filter,
                    members: _members,
                    onClear: () => viewModel.setFilter(const FeedFilter()),
                  ),
                ];
                return Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: columns == 1 ? 640 : columns * 420.0 + 48,
                    ),
                    child: _list(context, viewModel, l10n, columns, above, top),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _list(
    BuildContext context,
    FeedViewModel viewModel,
    AppLocalizations l10n,
    int columns,
    List<Widget> above,
    double top,
  ) {
    Widget still(Widget child) => Column(
      children: [
        SizedBox(height: top),
        ...above,
        Expanded(child: child),
      ],
    );
    if (!viewModel.isLoaded) {
      return still(
        viewModel.loadFailed
            ? LoadFailedMessage(onRetry: viewModel.refresh)
            : const Center(child: CircularProgressIndicator()),
      );
    }
    if (viewModel.items.isEmpty) {
      return still(
        FeedEmptyState(
          filtered: !viewModel.filter.isEmpty,
          onClearFilter: () => viewModel.setFilter(const FeedFilter()),
          onOpenToday: () => context.go('/g/${widget.groupId}/days'),
        ),
      );
    }
    final items = viewModel.items;
    // A narrowed view of one person's photos reads as a gallery.
    if (viewModel.filter.mine || viewModel.filter.memberId != null) {
      return still(
        FeedGrid(
          key: const Key('feed-grid'),
          items: items,
          controller: _scroll,
          hasMore: viewModel.hasMore,
          onImageFailed: viewModel.imageFailed,
          onOpen: (item) => context.push(
            '/g/${widget.groupId}/photo/${item.dayIndex}/${item.photo.memberId}',
          ),
        ),
      );
    }
    final rows = (items.length / columns).ceil();
    return ListView.builder(
      controller: _scroll,
      padding: EdgeInsets.only(top: top, bottom: 16),
      itemCount: 1 + rows + (viewModel.hasMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: above,
          );
        }
        final row = index - 1;
        if (row >= rows) {
          return const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: columns == 1 ? 0 : 16,
          children: [
            for (var column = 0; column < columns; column++)
              Expanded(
                child: row * columns + column < items.length
                    ? _card(context, viewModel, items[row * columns + column])
                    : const SizedBox.shrink(),
              ),
          ],
        );
      },
    );
  }

  Widget _card(BuildContext context, FeedViewModel viewModel, FeedItem item) =>
      FeedCard(
        key: ValueKey(item.key),
        item: item,
        onImageFailed: viewModel.imageFailed,
        onLike: (liked) => ServicesScope.of(context).likes.setLiked(
          widget.groupId,
          item.dayIndex,
          item.photo.memberId,
          liked,
        ),
        onOpen: () => context.push(
          '/g/${widget.groupId}/photo/${item.dayIndex}/${item.photo.memberId}',
        ),
      );
}

/// Photo columns for the width the feed gets beside the rail: one on a phone, two on a tablet, three
/// on a laptop and four on a large monitor.
int feedColumnsFor(double width) => width < 640
    ? 1
    : width < 960
    ? 2
    : width < 1360
    ? 3
    : 4;
