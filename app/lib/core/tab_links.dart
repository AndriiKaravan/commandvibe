/// Names that links use for the inner tabs of a page: `/panel?tab=members`, `/rating?tab=journal`.
library;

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
