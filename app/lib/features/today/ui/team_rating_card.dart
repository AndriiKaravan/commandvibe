import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/core/design/list_row.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/features/avatars/member_avatar.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The five leaders with the viewer's own row below them when they are further down, and the way to
/// the whole rating. Only places and points: never who skipped.
class TeamRatingCard extends StatelessWidget {
  const TeamRatingCard({
    super.key,
    required this.standings,
    required this.onOpenRating,
  });

  final Standings? standings;
  final VoidCallback onOpenRating;

  static const _shown = 5;

  @override
  Widget build(BuildContext context) {
    final current = standings;
    if (current == null || current.items.isEmpty) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final leaders = current.leaders(_shown);
    final mine = current.items.where((item) => item.mine).firstOrNull;
    final below = mine != null && !leaders.contains(mine);
    return AppCard(
      title: l10n.todayTeamRating,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final item in leaders) _row(l10n, item),
          if (below) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Center(child: Text('⋯')),
            ),
            _row(l10n, mine),
          ],
          const SizedBox(height: AppSpacing.sm),
          AppButton.secondary(
            key: const Key('open-rating'),
            label: l10n.todayFullRating,
            icon: Icons.arrow_forward,
            expand: true,
            onPressed: onOpenRating,
          ),
        ],
      ),
    );
  }

  Widget _row(AppLocalizations l10n, StandingItem item) => AppListRow(
    selected: item.mine,
    leading: SizedBox(
      width: 56,
      child: Row(
        children: [
          SizedBox(width: 20, child: Text('${item.rank}')),
          MemberAvatar(
            displayName: item.displayName,
            avatar: item.avatar,
            size: 32,
          ),
        ],
      ),
    ),
    title: item.displayName,
    trailing: Text(l10n.pointsShort(item.points)),
  );
}
