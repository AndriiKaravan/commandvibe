import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/features/avatars/member_avatar.dart';
import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Places with their prizes, then the three awards; services-free so it can be tested alone.
class FinalBody extends StatelessWidget {
  const FinalBody({super.key, required this.data, this.collage});

  final FinalData data;

  /// The collage, shown under the awards when it is ready.
  final Widget? collage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final prizes = data.prizes;
    String? placePrize(int rank) =>
        rank <= prizes.places.length && prizes.places[rank - 1].isNotEmpty
        ? prizes.places[rank - 1]
        : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(l10n.finalTop, style: text.titleLarge),
              if (data.top.isEmpty) Text(l10n.finalNoWinners),
              for (final place in data.top)
                _Row(
                  leading: Text(_medal(place.rank), style: text.headlineSmall),
                  person: place.person,
                  detail: l10n.finalPoints(place.person.value),
                  prize: placePrize(place.rank),
                ),
            ],
          ),
        ),
        GlassPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              Text(l10n.finalAwards, style: text.titleLarge),
              if (data.fastest case final person?)
                _Row(
                  leading: const Icon(Icons.bolt),
                  person: person,
                  detail: l10n.finalFastest(person.value),
                  prize: prizes.fastest,
                ),
              if (data.popularPhoto case final person?)
                _Row(
                  leading: const Icon(Icons.favorite),
                  person: person,
                  detail: l10n.finalPopular(
                    person.value,
                    (data.popularDay ?? 0) + 1,
                  ),
                  prize: prizes.popular,
                ),
              if (data.sympathy case final person?)
                _Row(
                  leading: const Icon(Icons.groups),
                  person: person,
                  detail: l10n.finalSympathy(person.value),
                  prize: prizes.sympathy,
                ),
              if (data.fastest == null &&
                  data.popularPhoto == null &&
                  data.sympathy == null)
                Text(l10n.finalNoAwards),
            ],
          ),
        ),
        ?collage,
      ],
    );
  }

  static String _medal(int rank) => switch (rank) {
    1 => '🥇',
    2 => '🥈',
    _ => '🥉',
  };
}

class _Row extends StatelessWidget {
  const _Row({
    required this.leading,
    required this.person,
    required this.detail,
    this.prize,
  });

  final Widget leading;
  final FinalPerson person;
  final String detail;
  final String? prize;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Row(
      spacing: 12,
      children: [
        SizedBox(width: 36, child: Center(child: leading)),
        MemberAvatar(
          displayName: person.displayName,
          avatar: person.avatar,
          size: 40,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(person.displayName, style: text.titleMedium),
              Text(detail, style: text.bodySmall),
              if (prize case final prize?)
                Text(
                  l10n.finalPrize(prize),
                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
