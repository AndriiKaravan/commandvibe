import 'package:commandvibe/core/design/app_chip.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/features/feed/data/feed_models.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// "All photos", "Mine", "Popular", a day and a member; each narrows the feed, and picking the same
/// value again clears it.
class FeedFiltersBar extends StatelessWidget {
  const FeedFiltersBar({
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

  /// "Mine" and a chosen member both name an author, so the one picked last replaces the other.
  FeedFilter _with({
    Object? day = _keep,
    Object? memberId = _keep,
    bool? mine,
    bool? popular,
  }) {
    final pickedMember = !identical(memberId, _keep) && memberId != null;
    return FeedFilter(
      day: identical(day, _keep) ? filter.day : day as int?,
      memberId: mine == true
          ? null
          : identical(memberId, _keep)
          ? filter.memberId
          : memberId as String?,
      mine: pickedMember ? false : mine ?? filter.mine,
      popular: popular ?? filter.popular,
    );
  }

  static const _keep = Object();

  /// The day menu's "All"; the member menu's is the empty string.
  static const _all = -1;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final memberName = members
        .where((m) => m.id == filter.memberId)
        .map((m) => m.displayName)
        .firstOrNull;
    // A wrap, not a sideways scroll: on a phone the last chips would sit out of sight.
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      child: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.sm,
        children: [
          AppChip(
            key: const Key('filter-all'),
            label: l10n.feedFilterAllPhotos,
            selected: filter.isEmpty,
            onSelected: (_) => onChanged(const FeedFilter()),
          ),
          AppChip(
            key: const Key('filter-popular'),
            label: l10n.feedFilterPopular,
            selected: filter.popular,
            onSelected: (value) => onChanged(_with(popular: value)),
          ),
          AppChip(
            key: const Key('filter-mine'),
            label: l10n.feedFilterMine,
            selected: filter.mine,
            onSelected: (value) => onChanged(_with(mine: value)),
          ),
          PopupMenuButton<int>(
            key: const Key('filter-day'),
            // A popup reads a null result as a cancelled menu, so "All" is a value of its own.
            onSelected: (value) =>
                onChanged(_with(day: value == _all ? null : value)),
            itemBuilder: (context) => [
              PopupMenuItem(value: _all, child: Text(l10n.feedFilterAll)),
              for (final day in days)
                PopupMenuItem(
                  value: day,
                  child: Text(l10n.daySheetTitle(day + 1)),
                ),
            ],
            child: _MenuChip(
              label: filter.day == null
                  ? l10n.feedFilterDay
                  : l10n.daySheetTitle(filter.day! + 1),
              active: filter.day != null,
            ),
          ),
          PopupMenuButton<String>(
            key: const Key('filter-member'),
            onSelected: (value) =>
                onChanged(_with(memberId: value.isEmpty ? null : value)),
            itemBuilder: (context) => [
              PopupMenuItem(value: '', child: Text(l10n.feedFilterAll)),
              for (final member in members)
                PopupMenuItem(
                  value: member.id,
                  child: Text(member.displayName),
                ),
            ],
            child: _MenuChip(
              label: memberName ?? l10n.feedFilterMember,
              active: filter.memberId != null,
            ),
          ),
        ],
      ),
    );
  }
}

/// A chip that opens a menu: the same pill as [AppChip], with an arrow.
class _MenuChip extends StatelessWidget {
  const _MenuChip({required this.label, required this.active});

  final String label;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final color = active
        ? glass.onAccent
        : Theme.of(context).colorScheme.onSurface;
    return Container(
      constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
      padding: const EdgeInsets.only(left: AppSpacing.md, right: AppSpacing.sm),
      decoration: BoxDecoration(
        color: active ? glass.accentFill : Colors.transparent,
        border: Border.all(color: active ? glass.accentFill : glass.border),
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(color: color, fontWeight: FontWeight.w600),
          ),
          Icon(Icons.arrow_drop_down, color: color),
        ],
      ),
    );
  }
}
