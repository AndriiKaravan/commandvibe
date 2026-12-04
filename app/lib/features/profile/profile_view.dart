import 'package:commandvibe/core/design/app_card.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/features/reports/ui/blocked_members_list.dart';
import 'package:commandvibe/features/profile/profile_columns.dart';
import 'package:commandvibe/features/profile/profile_link_row.dart';
import 'package:commandvibe/features/santa/ui/santa_summary_card.dart';
import 'package:commandvibe/core/platform/photo_source.dart';
import 'package:commandvibe/core/platform/file_saver.dart';
import 'package:commandvibe/core/locale/language_picker.dart';
import 'package:commandvibe/core/theme/app_theme_mode.dart';
import 'package:commandvibe/core/theme/theme_picker.dart';
import 'package:commandvibe/features/account/ui/account_link_card.dart';
import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/confirm_dialog.dart';
import 'package:commandvibe/core/ui/policy_links.dart';
import 'package:commandvibe/core/ui/tab_page.dart';
import 'package:commandvibe/features/avatars/avatar_picker_sheet.dart';
import 'package:commandvibe/features/groups/ui/delete_account_button.dart';
import 'package:commandvibe/features/groups/ui/group_home_view_model.dart';
import 'package:commandvibe/features/profile/analytics_switch.dart';
import 'package:commandvibe/features/profile/my_data_view_model.dart';
import 'package:commandvibe/features/profile/notification_settings_card.dart';
import 'package:commandvibe/features/profile/notification_settings_view_model.dart';
import 'package:commandvibe/features/profile/profile_card.dart';
import 'package:commandvibe/features/profile/profile_summary.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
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
  bool _ownsGroup = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_group != null) {
      return;
    }
    final services = ServicesScope.of(context);
    _live = GroupLive.of(context);
    // The group is read once for the whole shell; a page built without it (a test) reads its own.
    final shared = _live!.home;
    _group = (shared ?? _ownGroup(services))..addListener(_onGroupChanged);
    _ownsGroup = shared == null;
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

  GroupHomeViewModel _ownGroup(AppServices services) => GroupHomeViewModel(
    services.groups,
    services.realtime,
    groupId: widget.groupId,
    isOwner: widget.isOwner,
  )..start();

  @override
  void dispose() {
    _group?.removeListener(_onGroupChanged);
    if (_ownsGroup) {
      _group?.dispose();
    }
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

  /// Inside Telegram the chat app's colours rule, so there is nothing to choose.
  AppThemeMode? _themeChoice(BuildContext context) {
    final services = ServicesScope.of(context);
    return services.telegram == null ? services.themeMode : null;
  }

  Widget _links(AppLocalizations l10n, {required bool withPoints}) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (withPoints)
        ProfileLinkRow(
          key: const Key('open-points'),
          icon: Icons.receipt_long,
          label: l10n.profilePointsJournal,
          onTap: () => context.push('/g/${widget.groupId}/points'),
        ),
      ProfileLinkRow(
        key: const Key('open-help-player'),
        icon: Icons.help_outline,
        label: l10n.helpOpenPlayer,
        onTap: () => context.push('/help/player'),
      ),
      if (widget.isOwner)
        ProfileLinkRow(
          key: const Key('open-help-organizer'),
          icon: Icons.school_outlined,
          label: l10n.helpOpenOrganizer,
          onTap: () => context.push('/help/organizer'),
        ),
    ],
  );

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
                if (summary != null)
                  ProfileCard(
                    summary: summary,
                    onChangeAvatar: () => _changeAvatar(summary),
                    footer: _links(l10n, withPoints: true),
                  )
                else
                  AppCard(child: _links(l10n, withPoints: false)),
                SantaSummaryCard(groupId: widget.groupId),
              ],
              right: [
                NotificationSettingsCard(model: _notifications!),
                if (ServicesScope.of(context).language != null ||
                    _themeChoice(context) != null)
                  AppCard(
                    title: l10n.profileAppearanceTitle,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [
                        if (_themeChoice(context) case final themeMode?)
                          ThemePicker(themeMode: themeMode),
                        if (ServicesScope.of(context).language
                            case final language?)
                          LanguagePicker(language: language),
                      ],
                    ),
                  ),
                AppCard(
                  title: l10n.profileAccountTitle,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 12,
                    children: [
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
                          key: const Key('blocked-members'),
                          onPressed: () =>
                              showBlockedMembers(context, widget.groupId),
                          icon: const Icon(Icons.block),
                          label: Text(l10n.blockedTitle),
                        ),
                      if (!widget.isOwner)
                        TextButton.icon(
                          key: const Key('delete-my-data'),
                          onPressed: _deleteMyData,
                          icon: const Icon(Icons.delete_outline),
                          label: Text(l10n.deleteMyData),
                        ),
                      if (widget.isOwner) const DeleteAccountButton(),
                      PolicyLinks(opener: ServicesScope.of(context).links),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
          ],
        );
      },
    );
  }
}
