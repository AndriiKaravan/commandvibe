import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/onboarding/onboarding.dart';
import 'package:commandvibe/features/profile/profile_columns.dart';
import 'package:commandvibe/core/platform/photo_source.dart';
import 'package:commandvibe/core/platform/file_saver.dart';
import 'package:commandvibe/core/locale/language_picker.dart';
import 'package:commandvibe/core/theme/theme_picker.dart';
import 'package:commandvibe/features/account/ui/account_link_card.dart';
import 'package:commandvibe/features/screen/ui/screen_link_card.dart';
import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/core/ui/policy_links.dart';
import 'package:commandvibe/core/ui/tab_page.dart';
import 'package:commandvibe/features/avatars/avatar_picker_sheet.dart';
import 'package:commandvibe/features/avatars/member_avatar.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/groups/ui/delete_account_button.dart';
import 'package:commandvibe/features/groups/ui/group_deletion_widgets.dart';
import 'package:commandvibe/features/groups/ui/group_home_view_model.dart';
import 'package:commandvibe/features/photos/ui/complaints_view.dart';
import 'package:commandvibe/features/profile/analytics_switch.dart';
import 'package:commandvibe/features/profile/my_data_view_model.dart';
import 'package:commandvibe/features/profile/notification_settings_card.dart';
import 'package:commandvibe/features/profile/notification_settings_view_model.dart';
import 'package:commandvibe/features/profile/profile_card.dart';
import 'package:commandvibe/features/profile/profile_summary.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:ks_core/ks_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The fifth tab: "Me" for a member, "Group" for the organizer, who also gets the group's tools.
class ProfileView extends StatefulWidget {
  const ProfileView({super.key, required this.groupId, required this.isOwner});

  final String groupId;
  final bool isOwner;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  GroupHomeViewModel? _group;
  GroupLive? _live;
  NotificationSettingsViewModel? _notifications;
  bool _leaving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_group != null) {
      return;
    }
    final services = ServicesScope.of(context);
    _group =
        GroupHomeViewModel(
            services.groups,
            services.realtime,
            groupId: widget.groupId,
            isOwner: widget.isOwner,
          )
          ..addListener(_onGroupChanged)
          ..start();
    _live = GroupLive.of(context);
    if (widget.isOwner) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _offerOnboarding());
    }
    _notifications = NotificationSettingsViewModel(
      services.notifications,
      services.push.service,
      groupId: widget.groupId,
      syncToken: () async {
        await services.push.sync();
        await services.analytics.log(AnalyticsEvent.pushEnabled);
      },
    )..load();
  }

  @override
  void dispose() {
    _group?.dispose();
    _notifications?.dispose();
    super.dispose();
  }

  /// The server refused the group read: this member no longer belongs, so leave.
  void _onGroupChanged() {
    if (_group?.revoked == true && mounted && !_leaving) {
      _leaving = true;
      _signOut(revoked: true);
    }
  }

  Future<void> _deleteMyData() async {
    final l10n = AppLocalizations.of(context);
    final services = ServicesScope.of(context);
    final sure = await confirmDestructive(
      context,
      title: l10n.deleteMyDataTitle,
      body: l10n.deleteMyDataBody,
      confirmLabel: l10n.deleteMyDataConfirmLong,
      typeToConfirm: l10n.confirmWord,
    );
    if (!sure || !mounted) {
      return;
    }
    final model = MyDataViewModel(
      deleteOnServer: () => services.groups.deleteMyData(widget.groupId),
      endSession: () async {
        await services.sessions.clear();
        services.realtime.authChanged();
        if (mounted) {
          context.go('/');
        }
      },
      analytics: services.analytics,
    );
    final done = await model.delete();
    if (!done && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.deleteMyDataFailed)));
    }
    model.dispose();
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

  Future<void> _exportMyData() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final api = ServicesScope.of(context).api;
    try {
      final bytes = await api.getBytes('/groups/${widget.groupId}/me/export');
      await saveFile(bytes, 'commandvibe-my-data.zip', 'application/zip');
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.exportMyDataFailed)));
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

  Future<void> _removeMember(GroupMember member) async {
    final l10n = AppLocalizations.of(context);
    if (await confirmDestructive(
      context,
      title: l10n.memberRemoveTitle(member.displayName),
      body: l10n.memberRemoveBody,
      confirmLabel: l10n.memberRemoveConfirm,
    )) {
      await _group!.remove(member.id);
    }
  }

  Future<void> _rejectMember(GroupMember member) async {
    final l10n = AppLocalizations.of(context);
    if (await confirmDestructive(
      context,
      title: l10n.memberRejectTitle(member.displayName),
      body: l10n.memberRejectBody,
      confirmLabel: l10n.memberRejectConfirm,
    )) {
      await _group!.remove(member.id);
    }
  }

  Future<void> _confirmSignOut() async {
    final l10n = AppLocalizations.of(context);
    if (await confirmDestructive(
      context,
      title: widget.isOwner
          ? l10n.signOutOrganizerTitle
          : l10n.signOutMemberTitle,
      body: widget.isOwner ? l10n.signOutOrganizerBody : l10n.signOutMemberBody,
      confirmLabel: l10n.signOut,
    )) {
      await _signOut();
    }
  }

  /// A revoked member cannot authorize the token removal, so only a chosen sign-out sends it.
  Future<void> _signOut({bool revoked = false}) async {
    final services = ServicesScope.of(context);
    if (revoked) {
      await services.sessions.clear();
    } else {
      await services.push.signOut();
    }
    services.realtime.authChanged();
    if (mounted) {
      context.go('/');
    }
  }

  Future<void> _changeAvatar(ProfileSummary summary) {
    final services = ServicesScope.of(context);
    return AvatarPickerSheet.show(
      context,
      displayName: summary.displayName,
      current: summary.avatar,
      onPick: (id) async {
        await services.groups.setAvatar(widget.groupId, id);
        await _live!.standings.reload();
        await _group!.reload();
      },
      onPhoto: () async {
        final l10n = AppLocalizations.of(context);
        final messenger = ScaffoldMessenger.of(context);
        final photo = await services.photos.pick(PhotoOrigin.gallery);
        if (photo == null) {
          return;
        }
        try {
          await services.api.upload(
            'PUT',
            '/groups/${widget.groupId}/me/avatar-photo',
            photo.bytes,
            contentType: 'image/jpeg',
          );
          await _live!.standings.reload();
          await _group!.reload();
        } on Exception {
          messenger.showSnackBar(
            SnackBar(content: Text(l10n.avatarSaveFailed)),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final group = _group!;
    return ListenableBuilder(
      listenable: Listenable.merge([group, _live!.standings, _live!.progress]),
      builder: (context, _) {
        final summary = ProfileSummary.from(
          standings: _live!.standings.value,
          progress: _live!.progress.value,
        );
        return TabPage(
          maxWidth: 1100,
          title: group.groupName.isEmpty
              ? (widget.isOwner ? l10n.tabGroup : l10n.tabMe)
              : group.groupName,
          children: [
            ProfileColumns(
              left: [
                if (summary != null) ...[
                  ProfileCard(
                    summary: summary,
                    onChangeAvatar: () => _changeAvatar(summary),
                  ),
                  OutlinedButton.icon(
                    key: const Key('open-points'),
                    onPressed: () =>
                        context.push('/g/${widget.groupId}/points'),
                    icon: const Icon(Icons.receipt_long),
                    label: Text(l10n.profilePointsJournal),
                  ),
                ],
                AppCard(
                  title: l10n.santaTitle,
                  child: OutlinedButton.icon(
                    key: const Key('open-santa'),
                    onPressed: () => context.push('/g/${widget.groupId}/santa'),
                    icon: const Icon(Icons.card_giftcard),
                    label: Text(l10n.santaTitle),
                  ),
                ),
                AppCard(
                  title: l10n.helpPlayerTitle,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: const Key('open-help-player'),
                        onPressed: () => context.push('/help/player'),
                        icon: const Icon(Icons.help_outline),
                        label: Text(l10n.helpOpenPlayer),
                      ),
                      if (widget.isOwner)
                        OutlinedButton.icon(
                          key: const Key('open-help-organizer'),
                          onPressed: () => context.push('/help/organizer'),
                          icon: const Icon(Icons.school_outlined),
                          label: Text(l10n.helpOpenOrganizer),
                        ),
                    ],
                  ),
                ),
              ],
              right: [
                NotificationSettingsCard(model: _notifications!),
                AppCard(
                  title: l10n.profileAccountTitle,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
                      if (ServicesScope.of(context).language
                          case final language?)
                        LanguagePicker(language: language),
                      if (ServicesScope.of(context).themeMode
                          case final themeMode?)
                        ThemePicker(themeMode: themeMode),
                      if (!widget.isOwner)
                        AccountLinkCard(groupId: widget.groupId),
                      if (!widget.isOwner)
                        OutlinedButton.icon(
                          key: const Key('change-pin'),
                          onPressed: () =>
                              context.go('/pin?g=${widget.groupId}'),
                          icon: const Icon(Icons.pin_outlined),
                          label: Text(l10n.profileChangePin),
                        ),
                      OutlinedButton.icon(
                        key: const Key('sign-out'),
                        onPressed: _confirmSignOut,
                        icon: const Icon(Icons.logout),
                        label: Text(l10n.signOut),
                      ),
                    ],
                  ),
                ),
                AppCard(
                  title: l10n.profileDataTitle,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AnalyticsSwitch(
                        analytics: ServicesScope.of(context).analytics,
                      ),
                      TextButton.icon(
                        key: const Key('export-my-data'),
                        onPressed: _exportMyData,
                        icon: const Icon(Icons.download),
                        label: Text(l10n.exportMyData),
                      ),
                      if (!widget.isOwner)
                        TextButton.icon(
                          key: const Key('delete-my-data'),
                          onPressed: _deleteMyData,
                          icon: const Icon(Icons.delete_outline),
                          label: Text(l10n.deleteMyData),
                        ),
                      if (widget.isOwner) ...[
                        if (group.deletionAt == null)
                          DeleteGroupButton(
                            groupId: widget.groupId,
                            groupName: group.groupName,
                            onChanged: () async {
                              await group.reload();
                              await _live!.group.reload();
                            },
                          ),
                        const DeleteAccountButton(),
                      ],
                      PolicyLinks(opener: ServicesScope.of(context).links),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (widget.isOwner) ..._tools(context, l10n, group),
            if (group.loadFailed)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  l10n.networkError,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Text(
              l10n.membersTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            for (final member in group.active)
              _MemberTile(
                member: member,
                actions: [
                  if (widget.isOwner &&
                      (member.avatar?.startsWith(MemberAvatar.photoPrefix) ??
                          false))
                    IconButton(
                      key: Key('reset-avatar-${member.id}'),
                      tooltip: l10n.avatarTakeDown,
                      onPressed: () => _takeDownAvatar(member),
                      icon: const Icon(Icons.hide_image_outlined),
                    ),
                  if (widget.isOwner && !member.isOrganizer)
                    IconButton(
                      tooltip: l10n.remove,
                      onPressed: () => _removeMember(member),
                      icon: const Icon(Icons.person_remove_outlined),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }

  List<Widget> _tools(
    BuildContext context,
    AppLocalizations l10n,
    GroupHomeViewModel group,
  ) {
    final text = Theme.of(context).textTheme;
    Widget spaced(Widget child) =>
        Padding(padding: const EdgeInsets.only(bottom: 16), child: child);
    return [
      spaced(
        TutorialTarget(
          id: OnboardingTarget.calendar,
          child: FilledButton.icon(
            key: const Key('open-calendar'),
            onPressed: () => context.go('/g/${widget.groupId}/calendar'),
            icon: const Icon(Icons.edit_calendar),
            label: Text(l10n.groupCalendarButton),
          ),
        ),
      ),
      spaced(
        TutorialTarget(
          id: OnboardingTarget.invite,
          child: OutlinedButton.icon(
            key: const Key('open-invite'),
            onPressed: () => context.go('/g/${widget.groupId}/invite'),
            icon: const Icon(Icons.person_add),
            label: Text(l10n.groupInviteButton),
          ),
        ),
      ),
      spaced(
        TutorialTarget(
          id: OnboardingTarget.prizes,
          child: OutlinedButton.icon(
            key: const Key('open-prizes'),
            onPressed: () => context.push('/g/${widget.groupId}/prizes'),
            icon: const Icon(Icons.emoji_events_outlined),
            label: Text(l10n.prizesEdit),
          ),
        ),
      ),
      spaced(
        OutlinedButton.icon(
          key: const Key('open-personal-links'),
          onPressed: () => context.push('/g/${widget.groupId}/personal-links'),
          icon: const Icon(Icons.badge_outlined),
          label: Text(l10n.personalLinksTitle),
        ),
      ),
      spaced(
        OutlinedButton.icon(
          key: const Key('open-report'),
          onPressed: () => context.push('/g/${widget.groupId}/report'),
          icon: const Icon(Icons.insights),
          label: Text(l10n.reportOpen),
        ),
      ),
      spaced(ScreenLinkCard(groupId: widget.groupId)),
      spaced(ComplaintsButton(groupId: widget.groupId)),
      spaced(
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.groupLanguage),
          subtitle: Text(l10n.groupLanguageHint),
        ),
      ),
      spaced(
        SegmentedButton<String>(
          key: const Key('group-language'),
          segments: [
            ButtonSegment(value: 'uk', label: Text(l10n.languageUkrainian)),
            ButtonSegment(value: 'en', label: Text(l10n.languageEnglish)),
          ],
          selected: {group.language},
          onSelectionChanged: (choice) => group.setLanguage(choice.first),
        ),
      ),
      spaced(
        SwitchListTile(
          key: const Key('likes-count-only'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.groupLikesCountOnly),
          subtitle: Text(l10n.groupLikesCountOnlyHint),
          value: group.likesCountOnly,
          onChanged: group.setLikesCountOnly,
        ),
      ),
      spaced(
        SwitchListTile(
          key: const Key('viewer-names'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.groupViewerNames),
          subtitle: Text(l10n.groupViewerNamesHint),
          value: group.viewerNames,
          onChanged: group.setViewerNames,
        ),
      ),
      spaced(
        SwitchListTile(
          key: const Key('camera-only'),
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.groupCameraOnly),
          subtitle: Text(l10n.groupCameraOnlyHint),
          value: group.cameraOnly,
          onChanged: group.setCameraOnly,
        ),
      ),
      spaced(
        OutlinedButton.icon(
          key: const Key('open-my-groups'),
          onPressed: () => context.go('/org/groups?all=1'),
          icon: const Icon(Icons.groups),
          label: Text(l10n.myGroupsTitle),
        ),
      ),
      if (group.pending.isNotEmpty) ...[
        Text(l10n.pendingMembers, style: text.titleMedium),
        for (final member in group.pending)
          _MemberTile(
            member: member,
            actions: [
              TextButton(
                onPressed: () => group.approve(member.id),
                child: Text(l10n.approve),
              ),
              TextButton(
                onPressed: () => _rejectMember(member),
                child: Text(l10n.remove),
              ),
            ],
          ),
        const SizedBox(height: 16),
      ],
    ];
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.member, required this.actions});

  final GroupMember member;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      radius: 22,
      child: Row(
        children: [
          MemberAvatar(
            displayName: member.displayName,
            avatar: member.avatar,
            size: 36,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              member.displayName,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          ...actions,
        ],
      ),
    ),
  );
}
