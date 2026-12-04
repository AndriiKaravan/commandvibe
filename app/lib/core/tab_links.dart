/// Names that links use for the inner tabs of a page: `/panel?tab=members`, `/rating?tab=journal`.
library;

import 'package:go_router/go_router.dart';

const _panelTabs = ['overview', 'settings', 'members', 'santa', 'reports'];

/// The organizer panel's tab a link names; the first one for no name or an unknown one.
int panelTabIndex(String? name) {
  final index = _panelTabs.indexOf(name ?? '');
  return index < 0 ? 0 : index;
}

/// The rating's tab a link names: 1 for the points log, 0 for the leaderboard.
int ratingTabIndex(String? name) => name == 'journal' ? 1 : 0;

/// [route] made new again: a link that names a tab gets a key, so the same link sent twice still moves the tab
/// the person has changed by hand in between.
String freshLink(String route, {int? stamp}) {
  if (!route.contains('?tab=')) {
    return route;
  }
  return '$route&k=${stamp ?? DateTime.now().millisecondsSinceEpoch}';
}

/// The key [freshLink] added; 0 when there is none.
int linkKey(Uri uri) => int.tryParse(uri.queryParameters['k'] ?? '') ?? 0;

final _groupTab = RegExp(r'^/g/[^/]+/(feed|days|rating|me|panel)(\?|$)');

/// Opens [route] from a page that should stay under it: a tab is switched to, a sub-page is
/// stacked so "Back" returns here.
void openGroupLink(GoRouter router, String route) {
  if (_groupTab.hasMatch(route)) {
    router.go(route);
  } else {
    router.push(route);
  }
}
