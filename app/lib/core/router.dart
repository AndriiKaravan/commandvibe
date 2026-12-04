import 'package:commandvibe/features/groups/ui/personal_links_view.dart';
import 'package:commandvibe/features/final/ui/report_view.dart';
import 'package:commandvibe/features/final/ui/final_view.dart';
import 'package:commandvibe/features/screen/ui/big_screen_view.dart';
import 'package:commandvibe/features/prizes/ui/prizes_editor.dart';
import 'package:commandvibe/features/santa/ui/santa_view.dart';
import 'package:commandvibe/core/tab_links.dart';
import 'package:commandvibe/core/platform/observed_session_store.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:commandvibe/features/calendar/ui/calendar_editor_view.dart';
import 'package:commandvibe/features/calendar/ui/days_view.dart';
import 'package:commandvibe/features/calendar/ui/game_setup_view.dart';
import 'package:commandvibe/features/feed/ui/feed_view.dart';
import 'package:commandvibe/features/groups/ui/create_group_view.dart';
import 'package:commandvibe/features/groups/ui/invite_view.dart';
import 'package:commandvibe/features/groups/ui/my_groups_view.dart';
import 'package:commandvibe/features/account/ui/member_sign_in_view.dart';
import 'package:commandvibe/features/join/ui/join_view.dart';
import 'package:commandvibe/features/join/ui/pending_view.dart';
import 'package:commandvibe/features/join/ui/pin_setup_view.dart';
import 'package:commandvibe/features/join/ui/returning_view.dart';
import 'package:commandvibe/features/notifications/ui/notifications_view.dart';
import 'package:commandvibe/features/organizer_auth/ui/organizer_login_view.dart';
import 'package:commandvibe/features/photos/ui/complaints_view.dart';
import 'package:commandvibe/features/photos/ui/photo_viewer_view.dart';
import 'package:commandvibe/features/groups/ui/organizer_panel_view.dart';
import 'package:commandvibe/features/points/ui/points_journal_view.dart';
import 'package:commandvibe/features/profile/profile_view.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/features/shell/group_shell.dart';
import 'package:commandvibe/features/standings/ui/standings_view.dart';
import 'package:commandvibe/features/welcome/welcome_view.dart';
import 'package:commandvibe/features/help/help_view.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Where the app opens: an invite link wins, then the saved session, then the welcome screen.
Future<String> initialLocation(
  SessionStore sessions,
  String? inviteToken,
) async {
  if (inviteToken != null) {
    return Uri(path: '/join', queryParameters: {'t': inviteToken}).toString();
  }
  final session = await sessions.read();
  if (session == null) {
    return '/';
  }
  if (session.groupId != null) {
    return '/g/${session.groupId}';
  }
  return session.isOrganizer ? '/org/groups' : '/';
}

/// An App Link or Universal Link to `/j/<token>` that reaches the running app: the router has no page for it,
/// so it is turned into the join page the same way a cold start does.
GoRoute inviteLinkRoute() => GoRoute(
  path: '/j/:token',
  redirect: (context, state) => Uri(
    path: '/join',
    queryParameters: {'t': state.pathParameters['token']!},
  ).toString(),
);

/// The former Today tab: old pushes, links and installed builds still point there. A child of `/g/:groupId`.
GoRoute formerTodayRoute() => GoRoute(
  path: 'today',
  redirect: (context, state) => '/g/${state.pathParameters['groupId']}/days',
);

/// Where a person who may not open an organizer's page goes: the start without a session, their group as a member.
Future<String?> organizerGate(SessionStore sessions, String? groupId) async {
  final session = await sessions.read();
  if (session == null) {
    return '/';
  }
  return session.isOrganizer ? null : '/g/$groupId';
}

/// [sessions] doubles as the router's refresh signal: a lost session leaves protected pages at once.
GoRouter createRouter({
  required ObservedSessionStore sessions,
  required String initial,
}) {
  Future<String?> requireSession(GoRouterState state) async =>
      await sessions.read() == null ? '/' : null;

  // The calendar tools belong to the organizer; a member who opens the URL lands on the group.
  Future<String?> requireOrganizer(GoRouterState state) =>
      organizerGate(sessions, state.pathParameters['groupId']);

  return GoRouter(
    initialLocation: initial,
    refreshListenable: sessions,
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => WelcomeView(
          fromTelegram: ServicesScope.of(context).telegram != null,
          sessionEnded: ServicesScope.of(context).sessionEnded,
        ),
      ),
      // A linked Google or Apple account finds the person's groups without any link.
      GoRoute(
        path: '/member',
        builder: (context, state) => const MemberSignInView(),
      ),
      // The rules are public: they hold nothing of a group and help before joining too.
      GoRoute(
        path: '/help/:audience',
        builder: (context, state) => HelpView(
          audience: state.pathParameters['audience'] == 'organizer'
              ? HelpAudience.organizer
              : HelpAudience.player,
        ),
      ),
      // The meeting room's TV: no session, the link's secret is the whole access.
      GoRoute(
        path: '/screen/:token',
        builder: (context, state) =>
            BigScreenView(token: state.pathParameters['token']!),
      ),
      inviteLinkRoute(),
      GoRoute(
        path: '/join',
        builder: (context, state) =>
            JoinView(token: state.uri.queryParameters['t'] ?? ''),
        routes: [
          GoRoute(
            path: 'returning',
            builder: (context, state) =>
                ReturningView(token: state.uri.queryParameters['t'] ?? ''),
          ),
        ],
      ),
      GoRoute(
        path: '/waiting',
        redirect: (context, state) => requireSession(state),
        builder: (context, state) => PendingView(
          memberId: state.uri.queryParameters['m'] ?? '',
          groupId: state.uri.queryParameters['g'] ?? '',
        ),
      ),
      GoRoute(
        path: '/pin',
        redirect: (context, state) => requireSession(state),
        builder: (context, state) =>
            PinSetupView(groupId: state.uri.queryParameters['g'] ?? ''),
      ),
      GoRoute(
        path: '/org/login',
        builder: (context, state) => const OrganizerLoginView(),
      ),
      GoRoute(
        path: '/org/groups',
        redirect: (context, state) async {
          final session = await sessions.read();
          return session?.isOrganizer == true ? null : '/org/login';
        },
        builder: (context, state) =>
            MyGroupsView(showAll: state.uri.queryParameters['all'] == '1'),
      ),
      GoRoute(
        path: '/org/new',
        redirect: (context, state) async {
          final session = await sessions.read();
          return session?.isOrganizer == true ? null : '/org/login';
        },
        builder: (context, state) => const CreateGroupView(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => _GroupTabs(
          groupId: state.pathParameters['groupId']!,
          sessions: sessions,
          shell: shell,
        ),
        branches: [
          groupTab(
            'feed',
            requireSession,
            (state) => FeedView(groupId: state.pathParameters['groupId']!),
          ),
          groupTab(
            'days',
            requireSession,
            (state) => DaysView(groupId: state.pathParameters['groupId']!),
          ),
          groupTab(
            'rating',
            requireSession,
            (state) => StandingsView(
              groupId: state.pathParameters['groupId']!,
              initialTab: ratingTabIndex(state.uri.queryParameters['tab']),
              linkKey: linkKey(state.uri),
            ),
          ),
          groupTab(
            'me',
            requireSession,
            (state) => _ProfileTab(
              groupId: state.pathParameters['groupId']!,
              sessions: sessions,
            ),
          ),
          groupTab(
            'panel',
            requireOrganizer,
            (state) => OrganizerPanelView(
              groupId: state.pathParameters['groupId']!,
              initialTab: panelTabIndex(state.uri.queryParameters['tab']),
              linkKey: linkKey(state.uri),
            ),
          ),
        ],
      ),
      GoRoute(
        path: '/g/:groupId',
        redirect: (context, state) async {
          final gate = await requireSession(state);
          if (gate != null) {
            return gate;
          }
          // Only the bare group address lands on the first tab; sub-pages keep their own path.
          return state.uri.path == '/g/${state.pathParameters['groupId']}'
              ? '/g/${state.pathParameters['groupId']}/feed'
              : null;
        },
        builder: (context, state) =>
            GroupRootPage(groupId: state.pathParameters['groupId']!),
        routes: [
          formerTodayRoute(),
          GoRoute(
            path: 'calendar',
            redirect: (context, state) => requireOrganizer(state),
            builder: (context, state) =>
                CalendarEditorView(groupId: state.pathParameters['groupId']!),
          ),
          GoRoute(
            path: 'photo/:day/:memberId',
            builder: (context, state) => PhotoViewerView(
              groupId: state.pathParameters['groupId']!,
              dayIndex: int.tryParse(state.pathParameters['day']!) ?? 0,
              memberId: state.pathParameters['memberId']!,
            ),
          ),
          GoRoute(
            path: 'notifications',
            redirect: (context, state) => requireSession(state),
            builder: (context, state) =>
                NotificationsView(groupId: state.pathParameters['groupId']!),
          ),
          GoRoute(
            path: 'final',
            redirect: (context, state) => requireSession(state),
            builder: (context, state) =>
                FinalView(groupId: state.pathParameters['groupId']!),
          ),
          GoRoute(
            path: 'report',
            redirect: (context, state) => requireOrganizer(state),
            builder: (context, state) =>
                ReportView(groupId: state.pathParameters['groupId']!),
          ),
          GoRoute(
            path: 'personal-links',
            redirect: (context, state) => requireOrganizer(state),
            builder: (context, state) =>
                PersonalLinksView(groupId: state.pathParameters['groupId']!),
          ),
          GoRoute(
            path: 'prizes',
            redirect: (context, state) => requireOrganizer(state),
            builder: (context, state) =>
                PrizesEditorView(groupId: state.pathParameters['groupId']!),
          ),
          GoRoute(
            path: 'santa',
            redirect: (context, state) => requireSession(state),
            builder: (context, state) => _SantaPage(
              groupId: state.pathParameters['groupId']!,
              sessions: sessions,
            ),
          ),
          GoRoute(
            path: 'points',
            redirect: (context, state) => requireSession(state),
            builder: (context, state) =>
                PointsJournalView(groupId: state.pathParameters['groupId']!),
          ),
          GoRoute(
            path: 'complaints',
            redirect: (context, state) => requireOrganizer(state),
            builder: (context, state) =>
                ComplaintsView(groupId: state.pathParameters['groupId']!),
          ),
          GoRoute(
            path: 'invite',
            redirect: (context, state) => requireOrganizer(state),
            builder: (context, state) =>
                InviteView(groupId: state.pathParameters['groupId']!),
          ),
          GoRoute(
            path: 'setup',
            redirect: (context, state) => requireOrganizer(state),
            builder: (context, state) =>
                GameSetupView(groupId: state.pathParameters['groupId']!),
          ),
        ],
      ),
    ],
  );
}

StatefulShellBranch groupTab(
  String name,
  Future<String?> Function(GoRouterState state) redirect,
  Widget Function(GoRouterState state) build,
  // The tab path has the group id in it, so the branch cannot derive a default location;
  // a placeholder satisfies go_router's debug check, and tabs are opened with `go` (see _GroupTabs).
) => StatefulShellBranch(
  initialLocation: '/g/_/$name',
  routes: [
    GoRoute(
      path: '/g/:groupId/$name',
      redirect: (context, state) => redirect(state),
      // A tab keeps its state while the person moves between tabs, but never for another group (a push can open one).
      builder: (context, state) => KeyedSubtree(
        key: ValueKey(state.pathParameters['groupId']),
        child: build(state),
      ),
    ),
  ],
);

/// Branch order of the group shell.
const _tabNames = ['feed', 'days', 'rating', 'me', 'panel'];

/// Reads the session once to know whether the viewer owns the group, then frames the tabs.
class _GroupTabs extends StatelessWidget {
  const _GroupTabs({
    required this.groupId,
    required this.sessions,
    required this.shell,
  });

  final String groupId;
  final SessionStore sessions;
  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) => FutureBuilder<StoredSession?>(
    future: sessions.read(),
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return GroupShell(
        // Another group is another shell: its model and loaders must not carry over.
        key: ValueKey(groupId),
        groupId: groupId,
        isOwner: snapshot.data!.isOrganizer,
        currentIndex: shell.currentIndex,
        onSelected: (index) => context.go('/g/$groupId/${_tabNames[index]}'),
        child: shell,
      );
    },
  );
}

/// Reads the session once to know whether the viewer owns the group.
class _ProfileTab extends StatelessWidget {
  const _ProfileTab({required this.groupId, required this.sessions});

  final String groupId;
  final SessionStore sessions;

  @override
  Widget build(BuildContext context) => FutureBuilder<StoredSession?>(
    future: sessions.read(),
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return ProfileView(groupId: groupId, isOwner: snapshot.data!.isOrganizer);
    },
  );
}

/// Reads the session once to know whether the viewer organizes the group.
class _SantaPage extends StatelessWidget {
  const _SantaPage({required this.groupId, required this.sessions});

  final String groupId;
  final SessionStore sessions;

  @override
  Widget build(BuildContext context) => FutureBuilder<StoredSession?>(
    future: sessions.read(),
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      return SantaView(groupId: groupId, isOwner: snapshot.data!.isOrganizer);
    },
  );
}

/// The page under a group's sub-pages.
///
/// A sub-page opened with `go` (a bell entry, a push, a link) has only this page under it, so
/// "Back" lands here: it moves on to the group's tabs instead of showing an empty screen.
class GroupRootPage extends StatelessWidget {
  const GroupRootPage({super.key, required this.groupId});

  final String groupId;

  @override
  Widget build(BuildContext context) {
    // Depending on isCurrent rebuilds this page when the sub-page above it is popped.
    if (ModalRoute.isCurrentOf(context) ?? false) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && (ModalRoute.isCurrentOf(context) ?? false)) {
          GoRouter.of(context).go('/g/$groupId');
        }
      });
    }
    return const Scaffold(body: SizedBox.shrink());
  }
}
