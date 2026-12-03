import 'dart:async';

import 'package:commandvibe/core/design/app_button.dart';
import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/core/design/step_strip.dart';
import 'package:commandvibe/core/design/tab_strip.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/onboarding/onboarding.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/core/ui/tab_page.dart';
import 'package:commandvibe/features/avatars/member_avatar.dart';
import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/groups/ui/chat_webhook_card.dart';
import 'package:commandvibe/features/groups/ui/group_deletion_widgets.dart';
import 'package:commandvibe/features/groups/ui/group_home_view_model.dart';
import 'package:commandvibe/features/groups/ui/organizer_steps.dart';
import 'package:commandvibe/features/photos/ui/complaints_view.dart';
import 'package:commandvibe/features/prizes/data/prizes_models.dart';
import 'package:commandvibe/features/profile/profile_columns.dart';
import 'package:commandvibe/features/santa/ui/santa_summary_card.dart';
import 'package:commandvibe/features/screen/ui/screen_link_card.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ks_core/ks_core.dart';

/// The organizer's tab: three setup steps and the group's tools in five tabs.
class OrganizerPanelView extends StatefulWidget {
  const OrganizerPanelView({
    super.key,
    required this.groupId,
    this.initialTab = 0,
    this.linkKey = 0,
  });

  final String groupId;

  /// The tab a link names (`?tab=members`); a new one sent to a page already open moves it.
  final int initialTab;

  /// Changes with every arrival of a link, so the same link moves the tab again.
  final int linkKey;

  @override
  State<OrganizerPanelView> createState() => _OrganizerPanelViewState();
}

class _OrganizerPanelViewState extends State<OrganizerPanelView> {
  GroupHomeViewModel? _group;
  bool _ownsGroup = false;
  Future<(Calendar?, Prizes?)>? _setup;
  late int _tab = widget.initialTab;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_group != null) {
      return;
    }
    final services = ServicesScope.of(context);
    // The group is read once for the whole shell; a page built without it (a test) reads its own.
    final shared = GroupLive.of(context).home;
    _ownsGroup = shared == null;
    _group =
        shared ??
        (GroupHomeViewModel(
          services.groups,
          services.realtime,
          groupId: widget.groupId,
          isOwner: true,
        )..start());
    // Read at once, not only on the first realtime resync: the steps and the danger zone need it. The shell
    // reads its own model itself.
    if (_ownsGroup) {
      unawaited(_group!.reload());
    }
    _setup = _loadSetup(services);
    WidgetsBinding.instance.addPostFrameCallback((_) => _offerOnboarding());
  }

  /// What the steps need; a failed read only leaves its step undone.
  Future<(Calendar?, Prizes?)> _loadSetup(AppServices services) async {
    Future<T?> orNull<T>(Future<T> read) async {
      try {
        return await read;
      } on Exception {
        return null;
      }
    }

    final calendar = orNull(services.calendar.calendar(widget.groupId));
    final prizes = orNull(services.prizes.load(widget.groupId));
    return (await calendar, await prizes);
  }

  @override
  void didUpdateWidget(OrganizerPanelView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab ||
        oldWidget.linkKey != widget.linkKey) {
      _tab = widget.initialTab;
    }
  }

  @override
  void dispose() {
    if (_ownsGroup) {
      _group?.dispose();
    }
    super.dispose();
  }

  /// The first time an organizer opens their group, three bubbles point at the main tools.
  Future<void> _offerOnboarding() async {
    final tutorials = ServicesScope.of(context).tutorials;
    if (tutorials == null ||
        await tutorials.isCompleted(organizerOnboardingId)) {
      return;
    }
    if (mounted) {
      await tutorials.start(organizerOnboardingId, source: TutorialSource.auto);
    }
  }

  Future<void> _takeDownAvatar(GroupMember member) async {
    final l10n = AppLocalizations.of(context);
    final api = ServicesScope.of(context).api;
    if (await confirmDestructive(
      context,
      title: l10n.avatarTakeDownTitle(member.displayName),
      body: l10n.avatarTakeDownBody,
      confirmLabel: l10n.avatarTakeDown,
    )) {
      await api.post(
        '/groups/${widget.groupId}/members/${member.id}/avatar/reset',
      );
      await _group!.reload();
    }
  }

  Future<void> _removeMember(
    GroupMember member, {
    required bool rejecting,
  }) async {
    final l10n = AppLocalizations.of(context);
    final sure = await confirmDestructive(
      context,
      title: rejecting
          ? l10n.memberRejectTitle(member.displayName)
          : l10n.memberRemoveTitle(member.displayName),
      body: rejecting ? l10n.memberRejectBody : l10n.memberRemoveBody,
      confirmLabel: rejecting
          ? l10n.memberRejectConfirm
          : l10n.memberRemoveConfirm,
    );
    if (sure) {
      await _group!.remove(member.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final group = _group!;
    return ListenableBuilder(
      listenable: group,
      builder: (context, _) => TabPage(
        maxWidth: 1100,
        title: l10n.panelTitle,
        children: [
          _steps(l10n, group),
          const SizedBox(height: AppSpacing.md),
          AppTabStrip(
            labels: [
              l10n.panelTabOverview,
              l10n.panelTabSettings,
              l10n.panelTabMembers,
              l10n.panelTabSanta,
              l10n.panelTabReports,
            ],
            index: _tab,
            onChanged: (index) => setState(() => _tab = index),
          ),
          const SizedBox(height: AppSpacing.md),
          if (group.loadFailed)
            Text(
              l10n.networkError,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          switch (_tab) {
            0 => _overview(l10n, group),
            1 => _settings(l10n, group),
            2 => _members(l10n, group),
            3 => ProfileColumns(
              left: [SantaSummaryCard(groupId: widget.groupId)],
              right: const [],
            ),
            _ => _reports(l10n),
          },
        ],
      ),
    );
  }

  Widget _steps(AppLocalizations l10n, GroupHomeViewModel group) =>
      FutureBuilder<(Calendar?, Prizes?)>(
        future: _setup,
        builder: (context, snapshot) {
          final days = snapshot.data?.$1?.days.length ?? 0;
          final prizes = snapshot.data?.$2;
          final hasPrizes =
              prizes != null && (prizes.hidden || !prizes.isEmpty);
          final teammates = group.active.where((m) => !m.isOrganizer).length;
          final states = organizerStepStates(
            teammates: teammates,
            calendarDays: days,
            hasPrizes: hasPrizes,
          );
          return StepStrip(
            steps: [
              StepItem(
                title: l10n.panelStepInvite,
                caption: l10n.panelStepInviteCaption(teammates),
                icon: Icons.group_add_outlined,
                state: states[0],
                onTap: () => context.go('/g/${widget.groupId}/invite'),
              ),
              StepItem(
                title: l10n.panelStepCalendar,
                caption: days > 0
                    ? l10n.panelStepCalendarDone(days)
                    : l10n.panelStepCalendarTodo,
                icon: Icons.edit_calendar_outlined,
                state: states[1],
                wrap: (card) =>
                    TutorialTarget(id: OnboardingTarget.calendar, child: card),
                onTap: () => context.go('/g/${widget.groupId}/calendar'),
              ),
              StepItem(
                title: l10n.panelStepPrizes,
                caption: hasPrizes
                    ? l10n.panelStepPrizesDone
                    : l10n.panelStepPrizesTodo,
                icon: Icons.emoji_events_outlined,
                state: states[2],
                wrap: (card) =>
                    TutorialTarget(id: OnboardingTarget.prizes, child: card),
                onTap: () => context.push('/g/${widget.groupId}/prizes'),
              ),
            ],
          );
        },
      );

  Widget _overview(AppLocalizations l10n, GroupHomeViewModel group) =>
      ProfileColumns(
        left: [
          ?_pending(l10n, group),
          AppCard(
            title: l10n.panelCardInvite,
            subtitle: l10n.panelCardInviteHint,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TutorialTarget(
                id: OnboardingTarget.invite,
                child: AppButton.primary(
                  key: const Key('open-invite'),
                  label: l10n.groupInviteButton,
                  icon: Icons.person_add,
                  onPressed: () => context.go('/g/${widget.groupId}/invite'),
                ),
              ),
            ),
          ),
          ScreenLinkCard(groupId: widget.groupId),
        ],
        right: [
          AppCard(
            title: l10n.panelCardMembers(group.active.length),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                for (final member in group.active.take(5))
                  MemberTile(member: member, actions: const []),
              ],
            ),
          ),
        ],
      );

  Widget _settings(
    AppLocalizations l10n,
    GroupHomeViewModel group,
  ) => ProfileColumns(
    left: [
      AppCard(
        title: l10n.panelCardGame,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            TutorialTarget(
              id: OnboardingTarget.calendar,
              child: AppButton.primary(
                key: const Key('open-calendar'),
                label: l10n.groupCalendarButton,
                icon: Icons.edit_calendar,
                onPressed: () => context.go('/g/${widget.groupId}/calendar'),
              ),
            ),
            TutorialTarget(
              id: OnboardingTarget.prizes,
              child: AppButton.secondary(
                key: const Key('open-prizes'),
                label: l10n.prizesEdit,
                icon: Icons.emoji_events_outlined,
                onPressed: () => context.push('/g/${widget.groupId}/prizes'),
              ),
            ),
            Text(
              l10n.groupLanguage,
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Text(l10n.groupLanguageHint),
            SegmentedButton<String>(
              key: const Key('group-language'),
              segments: [
                ButtonSegment(value: 'uk', label: Text(l10n.languageUkrainian)),
                ButtonSegment(value: 'en', label: Text(l10n.languageEnglish)),
              ],
              selected: {group.language},
              onSelectionChanged: (choice) => group.setLanguage(choice.first),
            ),
          ],
        ),
      ),
    ],
    right: [
      AppCard(
        title: l10n.panelCardSwitches,
        child: Column(
          children: [
            SwitchListTile(
              key: const Key('likes-count-only'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.groupLikesCountOnly),
              subtitle: Text(l10n.groupLikesCountOnlyHint),
              value: group.likesCountOnly,
              onChanged: group.setLikesCountOnly,
            ),
            SwitchListTile(
              key: const Key('viewer-names'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.groupViewerNames),
              subtitle: Text(l10n.groupViewerNamesHint),
              value: group.viewerNames,
              onChanged: group.setViewerNames,
            ),
            SwitchListTile(
              key: const Key('camera-only'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.groupCameraOnly),
              subtitle: Text(l10n.groupCameraOnlyHint),
              value: group.cameraOnly,
              onChanged: group.setCameraOnly,
            ),
          ],
        ),
      ),
      ChatWebhookCard(groupId: widget.groupId),
      if (group.deletionAt == null)
        AppCard(
          key: const Key('danger-zone'),
          title: l10n.panelDangerZone,
          child: DeleteGroupButton(
            groupId: widget.groupId,
            groupName: group.groupName,
            onChanged: () async {
              final live = GroupLive.of(context);
              await group.reload();
              await live.group.reload();
            },
          ),
        ),
    ],
  );

  /// The people waiting for a decision; shown where the organizer lands from a notification too.
  Widget? _pending(AppLocalizations l10n, GroupHomeViewModel group) =>
      group.pending.isEmpty
      ? null
      : AppCard(
          title: l10n.pendingMembers,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              for (final member in group.pending)
                MemberTile(
                  member: member,
                  actions: [
                    TextButton(
                      onPressed: () => group.approve(member.id),
                      child: Text(l10n.approve),
                    ),
                    TextButton(
                      onPressed: () => _removeMember(member, rejecting: true),
                      child: Text(l10n.remove),
                    ),
                  ],
                ),
            ],
          ),
        );

  Widget _members(AppLocalizations l10n, GroupHomeViewModel group) =>
      ProfileColumns(
        left: [
          ?_pending(l10n, group),
          AppCard(
            title: l10n.membersTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: AppSpacing.sm,
              children: [
                for (final member in group.active)
                  MemberTile(
                    member: member,
                    actions: [
                      if (member.avatar?.startsWith(MemberAvatar.photoPrefix) ??
                          false)
                        IconButton(
                          key: Key('reset-avatar-${member.id}'),
                          tooltip: l10n.avatarTakeDown,
                          onPressed: () => _takeDownAvatar(member),
                          icon: const Icon(Icons.hide_image_outlined),
                        ),
                      if (!member.isOrganizer)
                        IconButton(
                          tooltip: l10n.remove,
                          onPressed: () =>
                              _removeMember(member, rejecting: false),
                          icon: const Icon(Icons.person_remove_outlined),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
        right: [
          AppCard(
            title: l10n.personalLinksTitle,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton.secondary(
                key: const Key('open-personal-links'),
                label: l10n.personalLinksTitle,
                icon: Icons.badge_outlined,
                onPressed: () =>
                    context.push('/g/${widget.groupId}/personal-links'),
              ),
            ),
          ),
          AppCard(
            title: l10n.myGroupsTitle,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: AppButton.secondary(
                key: const Key('open-my-groups'),
                label: l10n.myGroupsTitle,
                icon: Icons.groups,
                onPressed: () => context.go('/org/groups?all=1'),
              ),
            ),
          ),
        ],
      );

  Widget _reports(AppLocalizations l10n) => ProfileColumns(
    left: [
      AppCard(
        title: l10n.panelCardModeration,
        child: ComplaintsButton(groupId: widget.groupId),
      ),
    ],
    right: [
      AppCard(
        title: l10n.panelCardReport,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton.secondary(
            key: const Key('open-report'),
            label: l10n.reportOpen,
            icon: Icons.insights,
            onPressed: () => context.push('/g/${widget.groupId}/report'),
          ),
        ),
      ),
    ],
  );
}

/// A member of the group as one row: avatar, name and what the organizer can do with them.
class MemberTile extends StatelessWidget {
  const MemberTile({super.key, required this.member, required this.actions});

  final GroupMember member;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      MemberAvatar(
        displayName: member.displayName,
        avatar: member.avatar,
        size: 36,
      ),
      const SizedBox(width: AppSpacing.sm + 4),
      Expanded(
        child: Text(
          member.displayName,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      ...actions,
    ],
  );
}
