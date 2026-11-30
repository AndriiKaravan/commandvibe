import 'dart:async';

import 'package:commandvibe/core/push/session_identity.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/platform/observed_session_store.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/ui/adaptive_shell.dart';
import 'package:commandvibe/core/ui/shell_chrome.dart';
import 'package:commandvibe/features/groups/ui/group_home_view_model.dart';
import 'package:commandvibe/features/shell/group_chrome.dart';
import 'package:commandvibe/features/notifications/ui/group_effects.dart';
import 'package:commandvibe/features/notifications/ui/live_effects.dart';
import 'package:commandvibe/features/shell/access_watcher.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// The tabs in route order: five for everyone, and the organizer's panel as a sixth.
List<ShellTab> groupTabs(AppLocalizations l10n, {required bool isOwner}) => [
  ShellTab(label: l10n.tabToday, icon: Icons.today),
  ShellTab(label: l10n.tabDays, icon: Icons.calendar_month),
  ShellTab(label: l10n.tabFeed, icon: Icons.photo_library),
  ShellTab(label: l10n.tabRating, icon: Icons.emoji_events),
  ShellTab(label: l10n.tabMe, icon: Icons.person, wideLabel: l10n.tabMyProfile),
  if (isOwner)
    ShellTab(
      label: l10n.tabPanel,
      icon: Icons.tune,
      wideLabel: l10n.tabPanelWide,
    ),
];

/// The tabs of a group: five for everyone, and the organizer's panel as a sixth.
class GroupShell extends StatefulWidget {
  const GroupShell({
    super.key,
    required this.groupId,
    required this.isOwner,
    required this.currentIndex,
    required this.onSelected,
    required this.child,
  });

  final String groupId;
  final bool isOwner;
  final int currentIndex;
  final ValueChanged<int> onSelected;
  final Widget child;

  @override
  State<GroupShell> createState() => _GroupShellState();
}

class _GroupShellState extends State<GroupShell> {
  AccessWatcher? _watcher;
  GroupLive? _live;
  GroupEffects? _effects;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_watcher != null) {
      return;
    }
    final services = ServicesScope.of(context);
    _watcher = AccessWatcher(
      services.realtime,
      groupId: widget.groupId,
      onRevoked: _leave,
    )..start();
    _live = GroupLive(
      services.realtime,
      groupId: widget.groupId,
      loadProgress: () => services.progress.progress(widget.groupId),
      loadStandings: () => services.standings.standings(widget.groupId),
      loadNotifications: () => services.notifications.list(widget.groupId),
      loadGroup: () => services.groups.group(widget.groupId),
      onRevoked: _leave,
      isOwner: widget.isOwner,
      home:
          GroupHomeViewModel(
              services.groups,
              services.realtime,
              groupId: widget.groupId,
              isOwner: widget.isOwner,
            )
            ..start()
            ..reload(),
    )..start();
    unawaited(_startEffects(services.sessions));
  }

  Future<void> _startEffects(ObservedSessionStore sessions) async {
    final selfMemberId = memberIdOf(await sessions.read());
    if (!mounted) {
      return;
    }
    _effects = GroupEffects(
      ServicesScope.of(context).realtime,
      groupId: widget.groupId,
      selfMemberId: selfMemberId,
      currentTab: () => widget.currentIndex,
      onToast: _showToast,
    )..start();
    _effects!.addListener(() => setState(() {}));
    _effects!.select(widget.currentIndex);
  }

  void _showToast(LiveToast toast) {
    final l10n = AppLocalizations.of(context);
    final text = switch (toast) {
      LiveToast.dayOpened => l10n.liveToastDayOpened,
      LiveToast.myTurn => l10n.liveToastMyTurn,
      LiveToast.comment => l10n.liveToastComment,
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  void didUpdateWidget(GroupShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex) {
      _effects?.select(widget.currentIndex);
    }
  }

  Future<void> _leave() async {
    final services = ServicesScope.of(context);
    await services.sessions.clear();
    services.realtime.authChanged();
    if (mounted) {
      context.go('/');
    }
  }

  @override
  void dispose() {
    _watcher?.dispose();
    _live?.dispose();
    _effects?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GroupLiveScope(
      live: _live!,
      child: Builder(
        builder: (context) {
          final services = ServicesScope.of(context);
          final live = _live!;
          return AdaptiveShell(
            currentIndex: widget.currentIndex,
            onSelected: widget.onSelected,
            tabs: groupTabs(l10n, isOwner: widget.isOwner),
            badges: _effects?.dots ?? const {},
            topBar: GroupTopBar(
              live: live,
              isOwner: widget.isOwner,
              // The organizer's panel is the last tab.
              onManage: () => widget.onSelected(5),
              language: services.language,
            ),
            railHeader: _RailPart(
              builder: (extended) => GroupRailHeader(
                extended: extended,
                live: live,
                loadOwnedGroups: widget.isOwner ? services.groups.owned : null,
                onOpenGroup: (id) => context.go('/g/$id'),
              ),
            ),
            railFooter: _RailPart(
              builder: (extended) => GroupRailFooter(
                extended: extended,
                live: live,
                isOwner: widget.isOwner,
                // Inside Telegram the chat app's colours rule: there is nothing to switch.
                themeMode: services.telegram == null
                    ? services.themeMode
                    : null,
              ),
            ),
            child: widget.child,
          );
        },
      ),
    );
  }
}

/// A part of the rail that looks different on the wide rail and on the icon rail of a tablet.
class _RailPart extends StatelessWidget {
  const _RailPart({required this.builder});

  final Widget Function(bool extended) builder;

  @override
  Widget build(BuildContext context) =>
      builder(ShellChrome.layoutOf(context) == AppLayout.desktop);
}
