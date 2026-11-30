import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/features/standings/data/standings_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// "Your place: 3", the points, and what is left to the place above; only places and points, never who skipped.
class YourPlaceCard extends StatelessWidget {
  const YourPlaceCard({super.key, required this.standings});

  final Standings? standings;

  @override
  Widget build(BuildContext context) {
    final me = standings?.me;
    if (standings == null || standings!.items.isEmpty || me == null) {
      return const SizedBox.shrink();
    }
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final glass = context.glass;
    final nextRank = standings!.nextRank;
    return AppCard(
      key: const Key('your-place'),
      child: Row(
        spacing: AppSpacing.md,
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: glass.accentFill,
            child: Icon(
              Icons.emoji_events_outlined,
              color: glass.onAccent,
              size: 30,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.xs,
              children: [
                Text(l10n.ratingYourPlace(me.rank), style: text.titleLarge),
                Text(l10n.pointsShort(me.points), style: text.headlineSmall),
                if (me.toNext != null && nextRank != null)
                  Text(
                    l10n.myPlaceGap(nextRank, me.toNext!),
                    style: text.bodyMedium?.copyWith(
                      color: glass.textSecondary,
                    ),
                  )
                else
                  Text(
                    l10n.myPlaceLeader,
                    key: const Key('place-leader'),
                    style: text.bodyMedium?.copyWith(
                      color: glass.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
