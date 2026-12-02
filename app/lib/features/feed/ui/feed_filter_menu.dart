import 'package:commandvibe/core/ui/adaptive_sheet.dart';
import 'package:commandvibe/features/feed/data/feed_models.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

enum _Choice { all, popular, mine, day, member }

/// The feed's filters behind "more" in the title bar: one choice at a time narrows the feed.
class FeedFilterMenu extends StatelessWidget {
  const FeedFilterMenu({
    super.key,
    required this.filter,
    required this.days,
    required this.members,
    required this.onChanged,
  });

  final FeedFilter filter;

  /// Day indexes that can have photos.
  final List<int> days;
  final List<GroupMember> members;
  final ValueChanged<FeedFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    CheckedPopupMenuItem<_Choice> item(
      _Choice value,
      String label,
      bool on, {
      bool enabled = true,
    }) => CheckedPopupMenuItem(
      key: Key('filter-${value.name}'),
      value: value,
      checked: on,
      enabled: enabled,
      child: Text(label),
    );
    return PopupMenuButton<_Choice>(
      key: const Key('feed-filters'),
      tooltip: l10n.feedFilters,
      icon: const Icon(Icons.more_vert),
      onSelected: (choice) => _choose(context, choice),
      itemBuilder: (context) => [
        item(_Choice.all, l10n.feedFilterAllPhotos, filter.isEmpty),
        item(_Choice.popular, l10n.feedFilterPopular, filter.popular),
        item(_Choice.mine, l10n.feedFilterMine, filter.mine),
        item(
          _Choice.day,
          '${l10n.feedFilterDay}…',
          filter.day != null,
          enabled: days.isNotEmpty,
        ),
        item(
          _Choice.member,
          '${l10n.feedFilterMember}…',
          filter.memberId != null,
          enabled: members.isNotEmpty,
        ),
      ],
    );
  }

  Future<void> _choose(BuildContext context, _Choice choice) async {
    final l10n = AppLocalizations.of(context);
    switch (choice) {
      case _Choice.all:
        onChanged(const FeedFilter());
      case _Choice.popular:
        onChanged(const FeedFilter(popular: true));
      case _Choice.mine:
        onChanged(const FeedFilter(mine: true));
      case _Choice.day:
        final day = await _pick<int>(context, [
          for (final day in days) (day, l10n.daySheetTitle(day + 1)),
        ]);
        if (day != null) {
          onChanged(FeedFilter(day: day));
        }
      case _Choice.member:
        final id = await _pick<String>(context, [
          for (final member in members) (member.id, member.displayName),
        ]);
        if (id != null) {
          onChanged(FeedFilter(memberId: id));
        }
    }
  }

  Future<T?> _pick<T>(BuildContext context, List<(T, String)> options) =>
      showAdaptiveSheet<T>(
        context,
        builder: (context) => SafeArea(
          child: ConstrainedBox(
            // A long list must leave something above it to tap the sheet away.
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.7,
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final (value, label) in options)
                  ListTile(
                    title: Text(label),
                    onTap: () => Navigator.of(context).pop(value),
                  ),
              ],
            ),
          ),
        ),
      );
}

/// The filter in force, with a way to drop it; nothing while all photos are shown.
class ActiveFilterChip extends StatelessWidget {
  const ActiveFilterChip({
    super.key,
    required this.filter,
    required this.members,
    required this.onClear,
  });

  final FeedFilter filter;
  final List<GroupMember> members;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (filter.isEmpty) {
      return const SizedBox.shrink();
    }
    final label = filter.popular
        ? l10n.feedFilterPopular
        : filter.mine
        ? l10n.feedFilterMine
        : filter.day != null
        ? l10n.daySheetTitle(filter.day! + 1)
        : members
                  .where((member) => member.id == filter.memberId)
                  .map((member) => member.displayName)
                  .firstOrNull ??
              l10n.feedFilterMember;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: InputChip(
          key: const Key('active-filter'),
          label: Text(label),
          onDeleted: onClear,
        ),
      ),
    );
  }
}
