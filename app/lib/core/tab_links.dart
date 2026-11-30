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
