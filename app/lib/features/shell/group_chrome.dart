import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/locale/app_language.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/theme/app_theme_mode.dart';
import 'package:commandvibe/core/theme/theme_picker.dart';
import 'package:commandvibe/core/ui/shell_top_bar.dart';
import 'package:commandvibe/features/avatars/member_avatar.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/notifications/ui/group_bell.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// The bar over a group's pages on a tablet and a desktop: the group and the day, the bell, the
/// language and, for the organizer, the way to managing the group.
class GroupTopBar extends StatelessWidget {
  const GroupTopBar({
    super.key,
    required this.live,
    required this.isOwner,
    required this.onManage,
    this.language,
  });

  final GroupLive live;
  final bool isOwner;
  final VoidCallback onManage;
  final AppLanguage? language;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: Listenable.merge([live.group, live.progress]),
      builder: (context, _) {
        final progress = live.progress.value;
        final day = progress?.currentDay;
        return ShellTopBar(
          title: live.group.value?.name ?? '',
          subtitle: day == null || progress == null
              ? null
              : l10n.shellDayOf(day + 1, progress.days.length),
          actions: [
            const GroupBell(),
            if (language case final language?)
              _LanguageButton(language: language),
            if (isOwner) ...[
              const SizedBox(width: AppSpacing.sm),
              AppButton.secondary(
                key: const Key('manage-group'),
                label: l10n.shellManageGroup,
                icon: Icons.tune,
                onPressed: onManage,
              ),
            ],
          ],
        );
      },
    );
  }
}

class _LanguageButton extends StatelessWidget {
  const _LanguageButton({required this.language});

  final AppLanguage language;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: language,
      builder: (context, _) => PopupMenuButton<LanguageChoice>(
        key: const Key('top-bar-language'),
        tooltip: l10n.appLanguage,
        icon: const Icon(Icons.language),
        initialValue: language.choice,
        onSelected: language.choose,
        itemBuilder: (context) => [
          PopupMenuItem(
            value: LanguageChoice.device,
            child: Text(l10n.languageDevice),
          ),
          PopupMenuItem(
            value: LanguageChoice.ukrainian,
            child: Text(l10n.languageUkrainian),
          ),
          PopupMenuItem(
            value: LanguageChoice.english,
            child: Text(l10n.languageEnglish),
          ),
        ],
      ),
    );
  }
}

/// The top of the side rail: the brand and, for an organizer with several groups, a switcher.
class GroupRailHeader extends StatefulWidget {
  const GroupRailHeader({
    super.key,
    required this.extended,
    required this.live,
    required this.loadOwnedGroups,
    required this.onOpenGroup,
  });

  /// The wide rail with the brand's name; false is the icon rail of a tablet.
  final bool extended;
  final GroupLive live;

  /// The organizer's groups; null for a member, who has one group and no switcher.
  final Future<List<OwnedGroup>> Function()? loadOwnedGroups;
  final ValueChanged<String> onOpenGroup;

  @override
  State<GroupRailHeader> createState() => _GroupRailHeaderState();
}

class _GroupRailHeaderState extends State<GroupRailHeader> {
  List<OwnedGroup> _groups = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final load = widget.loadOwnedGroups;
    if (load == null) {
      return;
    }
    try {
      final groups = await load();
      if (mounted) {
        setState(() => _groups = groups);
      }
    } on Exception {
      // Without the list the bar just shows the group it is in.
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;
    final brand = Row(
      mainAxisAlignment: widget.extended
          ? MainAxisAlignment.start
          : MainAxisAlignment.center,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: glass.primaryButton,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(
              Icons.auto_awesome,
              size: 20,
              color: Theme.of(context).colorScheme.onPrimary,
            ),
          ),
        ),
        if (widget.extended) ...[
          const SizedBox(width: AppSpacing.sm),
          Text(
            'CommandVibe',
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          brand,
          if (widget.extended && _groups.length > 1) _switcher(context),
        ],
      ),
    );
  }

  Widget _switcher(BuildContext context) {
    final glass = context.glass;
    return ListenableBuilder(
      listenable: widget.live.group,
      builder: (context, _) => PopupMenuButton<String>(
        key: const Key('group-switcher'),
        onSelected: widget.onOpenGroup,
        itemBuilder: (context) => [
          for (final group in _groups)
            PopupMenuItem(value: group.id, child: Text(group.name)),
        ],
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSizes.touchTarget),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          decoration: BoxDecoration(
            border: Border.all(color: glass.border),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.live.group.value?.name ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const Icon(Icons.unfold_more, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

/// The bottom of the side rail: who is looking and in which role.
class GroupRailFooter extends StatelessWidget {
  const GroupRailFooter({
    super.key,
    required this.extended,
    required this.live,
    required this.isOwner,
    this.themeMode,
  });

  final bool extended;
  final GroupLive live;
  final bool isOwner;

  /// The light/dark choice; the rail shows its button when there is one.
  final AppThemeMode? themeMode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final glass = context.glass;
    return ListenableBuilder(
      listenable: Listenable.merge([live.standings, live.group]),
      builder: (context, _) {
        final me = live.standings.value?.items
            .where((item) => item.mine)
            .firstOrNull;
        // An organizer who does not play has no name of their own here: the group stands for them.
        final groupName = live.group.value?.name;
        final avatar = me == null
            ? CircleAvatar(
                radius: 20,
                backgroundColor: glass.accentFill,
                child: Icon(Icons.person, color: glass.onAccent),
              )
            : MemberAvatar(
                displayName: me.displayName,
                avatar: me.avatar,
                size: 40,
              );
        return Padding(
          // The narrow rail is 72 px wide: its button needs 48 of them.
          padding: EdgeInsets.all(extended ? AppSpacing.md : AppSpacing.sm),
          child: Flex(
            direction: extended ? Axis.horizontal : Axis.vertical,
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: extended
                ? MainAxisAlignment.start
                : MainAxisAlignment.center,
            children: [
              avatar,
              if (extended) ...[
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (me != null || groupName != null)
                        Text(
                          me?.displayName ?? groupName!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      Text(
                        isOwner ? l10n.roleOrganizer : l10n.roleMember,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: glass.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (themeMode case final mode?) ThemeMenuButton(themeMode: mode),
            ],
          ),
        );
      },
    );
  }
}
