import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/features/feed/data/feed_models.dart';
import 'package:commandvibe/features/feed/ui/feed_filters_bar.dart';
import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/features/final/ui/report_body.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/groups/ui/create_group_view.dart';
import 'package:commandvibe/features/groups/ui/organizer_panel_view.dart';
import 'package:commandvibe/features/prizes/data/prizes_models.dart';
import 'package:commandvibe/features/prizes/ui/prizes_card.dart';
import 'package:commandvibe/features/santa/data/santa_models.dart';
import 'package:commandvibe/features/santa/data/santa_repository.dart';
import 'package:commandvibe/features/santa/ui/santa_view.dart';
import 'package:commandvibe/features/santa/ui/santa_view_model.dart';
import 'package:commandvibe/features/welcome/welcome_view.dart';
import 'package:flutter/material.dart';
import 'package:ks_core/testing.dart';

import 'fake_app.dart';
import 'key_screens.dart';

/// One screen for a golden image: what to draw and, when it needs the app's services, the services around it.
class Scene {
  Scene(this.child, {this.services, this.live});

  final Widget child;
  final AppServices? services;
  final GroupLive? live;
}

/// A page that holds one column the way the real single-column pages do.
Widget _column(Widget child) => Center(
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: singleColumnMaxWidth),
    child: child,
  ),
);

typedef SceneBuilder = Future<Scene> Function();

class _FakeSanta implements SantaRepository {
  @override
  Future<SantaState> load(String groupId) async => SantaState(
    enabled: true,
    drawAt: DateTime.utc(2026, 12, 20, 12),
    budget: 'до 500 грн',
    participants: 5,
    names: const ['Олена', 'Тарас', 'Марта', 'Ігор', 'Соломія'],
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

/// What a group's server answers while the organizer looks at the panel.
FakeBackend panelBackend() => FakeBackend({
  'GET /groups/g1': (_) => groupJson(),
  'GET /groups/g1/members': (_) => [
    memberJson('o', 'Андрій', organizer: true),
    memberJson('m1', 'Олена'),
    memberJson('m2', 'Тарас'),
    memberJson('p1', 'Марта', pending: true),
  ],
  'GET /groups/g1/calendar': (_) => {
    'game': null,
    'days': <Object?>[],
    'serverTime': '2026-12-03T08:00:00.000Z',
  },
  'GET /groups/g1/prizes': (_) => {
    'places': ['Термокружка', 'Настільна гра'],
  },
  'GET /groups/g1/santa': (_) => {'enabled': false},
});

Future<Scene> _panel(int tab) async {
  final services = await fakeServices(panelBackend(), organizer: true);
  final live = fakeGroupLive(services, isOwner: true);
  return Scene(
    OrganizerPanelView(groupId: 'g1', initialTab: tab),
    services: services,
    live: live,
  );
}

Future<Scene> _santa() async {
  final model = SantaViewModel(
    _FakeSanta(),
    FakeRealtimeClient(),
    groupId: 'g1',
  )..start();
  await model.reload();
  // The body reaches for the services (the group's loaders among them) when a card needs them.
  final services = await fakeServices(FakeBackend({}));
  return Scene(
    _column(SantaBody(viewModel: model, isOwner: false)),
    services: services,
    live: fakeGroupLive(services),
  );
}

Future<Scene> _invite() async {
  final services = await fakeServices(FakeBackend({}));
  return Scene(
    _column(
      const ShareInvite(
        inviteUrl: 'https://commandvibe.karavanstudio.dev/j/abc123',
        groupId: 'g1',
        groupName: 'Відділ продажів',
      ),
    ),
    services: services,
    live: fakeGroupLive(services),
  );
}

Scene _report() => Scene(
  _column(
    ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ReportBody(
          report: HrReport.fromJson({
            'engagement': {
              'joined': 12,
              'active': 11,
              'played': 9,
              'playedShare': 0.82,
            },
            'days': [
              for (var i = 0; i < 5; i++)
                {
                  'dayIndex': i,
                  'done': 9 - i,
                  'total': 11,
                  'share': (9 - i) / 11,
                },
            ],
            'tasks': [
              {
                'dayIndex': 0,
                'title': 'Найсмішніша чашка в офісі',
                'done': 9,
                'likes': 20,
              },
            ],
          }),
        ),
      ],
    ),
  ),
);

Scene _prizes() => Scene(
  Padding(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: PrizesCard(
      prizes: const Prizes(
        places: ['Термокружка', 'Настільна гра', 'Набір стікерів'],
        fastest: 'Кава на тиждень',
        popular: 'Сертифікат',
      ),
    ),
  ),
);

Scene _feedFilters() => Scene(
  Padding(
    padding: const EdgeInsets.all(AppSpacing.md),
    child: FeedFiltersBar(
      filter: const FeedFilter(popular: true),
      days: const [0, 1, 2],
      members: const [
        GroupMember(
          id: 'm1',
          displayName: 'Олена',
          status: 'active',
          isOrganizer: false,
        ),
      ],
      onChanged: (_) {},
    ),
  ),
);

/// Every screen of the app for the golden images, by the name of its file.
Map<String, SceneBuilder> allScenes() => {
  for (final entry in keyScreens.entries)
    entry.key: () async => Scene(entry.value()),
  'welcome': () async => Scene(const WelcomeView()),
  'panel_overview': () => _panel(0),
  'panel_settings': () => _panel(1),
  'panel_members': () => _panel(2),
  'panel_santa': () => _panel(3),
  'panel_reports': () => _panel(4),
  'santa': _santa,
  'invite': _invite,
  'report': () async => _report(),
  'prizes': () async => _prizes(),
  'feed_filters': () async => _feedFilters(),
};
