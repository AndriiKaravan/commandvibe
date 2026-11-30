import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/ui/status_message.dart';
import 'package:commandvibe/features/avatars/member_avatar.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The rating rows; a row slides to its new place when the order changes.
class StandingsList extends StatelessWidget {
  const StandingsList({
    super.key,
    required this.items,
    required this.trend,
    this.onOpenHelp,
  });

  final List<StandingItem> items;

  /// Places gained or lost since the previous reading, by member id.
  final Map<String, int> trend;

  /// Opens the rules from the empty board; without it the board only says why it is empty.
  final VoidCallback? onOpenHelp;

  static const rowHeight = 60.0;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      final l10n = AppLocalizations.of(context);
      return StatusMessage(
        icon: Icons.leaderboard_outlined,
        title: l10n.ratingEmpty,
        body: l10n.ratingEmptyBody,
        actionLabel: l10n.ratingEmptyAction,
        actionIcon: Icons.help_outline,
        onAction: onOpenHelp,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Header(),
        SizedBox(
          height: rowHeight * items.length,
          child: Stack(
            children: [
              for (var index = 0; index < items.length; index++)
                AnimatedPositioned(
                  key: ValueKey(items[index].memberId),
                  duration: const Duration(milliseconds: 400),
                  curve: Curves.easeInOut,
                  top: index * rowHeight,
                  left: 0,
                  right: 0,
                  height: rowHeight,
                  child: _Row(
                    item: items[index],
                    change: trend[items[index].memberId],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = Theme.of(
      context,
    ).textTheme.labelMedium?.copyWith(color: context.glass.textSecondary);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm + 4,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        spacing: 10,
        children: [
          SizedBox(
            width: 36,
            // "Place" in a narrow column: smaller rather than cut to "Mis…".
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(l10n.ratingColumnPlace, style: style),
            ),
          ),
          const SizedBox(width: 34),
          Expanded(child: Text(l10n.ratingColumnMember, style: style)),
          Text(l10n.ratingColumnPoints, style: style),
        ],
      ),
    );
  }
}

/// The place: a medal for the first three, the plain number after.
class _Place extends StatelessWidget {
  const _Place({required this.rank});

  final int rank;

  static const _medals = [
    Color(0xFFF6C945), // gold
    Color(0xFFC9CFDA), // silver
    Color(0xFFD99A63), // bronze
  ];

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleMedium;
    final label = '${AppLocalizations.of(context).ratingColumnPlace} $rank';
    final medal = rank >= 1 && rank <= 3;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: medal
          ? Container(
              key: Key('medal-$rank'),
              width: 32,
              height: 32,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _medals[rank - 1],
                shape: BoxShape.circle,
              ),
              // Dark on every medal colour, light theme or dark.
              child: Text(
                '$rank',
                style: style?.copyWith(color: const Color(0xFF1B2133)),
              ),
            )
          : SizedBox(
              width: 36,
              child: Text('$rank', textAlign: TextAlign.center, style: style),
            ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.item, required this.change});

  final StandingItem item;
  final int? change;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final glass = context.glass;
    final moved = change ?? 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: DecoratedBox(
        key: Key('standing-${item.displayName}${item.mine ? '-mine' : ''}'),
        decoration: BoxDecoration(
          color: item.mine ? glass.accentFill : null,
          border: item.mine
              ? null
              : Border(bottom: BorderSide(color: glass.border)),
          borderRadius: item.mine ? BorderRadius.circular(AppRadius.sm) : null,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm + 4),
          child: LayoutBuilder(
            builder: (context, box) => Row(
              spacing: 10,
              children: [
                _Place(rank: item.rank),
                MemberAvatar(
                  displayName: item.displayName,
                  avatar: item.avatar,
                  size: 34,
                ),
                Expanded(
                  child: Text(
                    item.displayName,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: item.mine ? FontWeight.w700 : FontWeight.w500,
                    ),
                  ),
                ),
                // Sits at the end at its own size, and shrinks to at most half the row at a large text size.
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: box.maxWidth / 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      spacing: 10,
                      children: [
                        if (item.fans > 0) Text('❤ ${item.fans}'),
                        if (moved != 0)
                          Text(
                            moved > 0 ? '↑$moved' : '↓${-moved}',
                            style: TextStyle(
                              color: moved > 0 ? glass.success : scheme.error,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        Text(l10n.pointsShort(item.points)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
