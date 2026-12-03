import 'package:commandvibe/features/progress/data/progress_models.dart';
import 'package:commandvibe/core/design/tokens.dart';
import 'package:commandvibe/core/realtime/group_live.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/ui/window_size.dart';
import 'package:commandvibe/features/feed/data/feed_models.dart';
import 'package:commandvibe/features/feed/ui/feed_filter_menu.dart';
import 'package:commandvibe/features/feed/ui/feed_view.dart';
import 'package:commandvibe/features/comments/data/comments_models.dart';
import 'package:commandvibe/features/comments/ui/comments_section.dart';
import 'package:commandvibe/features/join/ui/join_view.dart';
import 'package:commandvibe/features/photos/data/photos_models.dart';
import 'package:commandvibe/features/photos/ui/photo_viewer_view.dart';
import 'package:commandvibe/features/final/data/final_models.dart';
import 'package:commandvibe/features/final/ui/report_body.dart';
import 'package:commandvibe/features/groups/ui/create_group_view.dart';
import 'package:commandvibe/features/groups/ui/organizer_panel_view.dart';
import 'package:commandvibe/features/prizes/data/prizes_models.dart';
import 'package:commandvibe/features/shell/group_chrome.dart';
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
  'GET /groups/g1/chat-webhook': (_) => {
    'kind': 'slack',
    'hint': 'hooks.slack.com…/tXYZ',
  },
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
      ShareInvite(
        inviteUrl: 'https://commandvibe.karavanstudio.dev/j/abc123',
        groupId: 'g1',
        groupName: 'Відділ продажів',
        onReset: () async {},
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
  ActiveFilterChip(
    filter: const FeedFilter(popular: true),
    members: const [],
    onClear: () {},
  ),
);

Map<String, Object?> _feedItem(
  String memberId,
  String name,
  int day,
  String task, {
  int likes = 0,
  int comments = 0,
  bool mine = false,
  String? caption,
}) => {
  'memberId': memberId,
  'displayName': name,
  'caption': ?caption,
  'likes': {'count': likes, 'mine': false, 'canLike': !mine},
  'commentCount': comments,
  'submittedAt': '2026-12-0${day + 1}T09:30:00.000Z',
  'access': 'full',
  'photoUrl': '/photos/g1/$day/$memberId.jpg',
  'blurUrl': '/photos/g1/$day/$memberId.blur.jpg',
  'width': 1200,
  'height': 900,
  'mine': mine,
  'dayIndex': day,
  'taskTitle': {'uk': task},
  'revealAt': '2026-12-0${day + 1}T18:00:00.000Z',
};

Map<String, Object?> _openDay(int index, String title, String description) => {
  'dayIndex': index,
  'date': '2026-12-0${index + 1}',
  'opensAt': '2026-12-0${index + 1}T07:00:00.000Z',
  'state': 'open',
  'task': {
    'title': {'uk': title},
    'description': {'uk': description},
  },
};

Future<Scene> feedScene() async {
  final backend = panelBackend()
    ..routes['GET /groups/g1/feed'] = (_) => {
      'items': [
        _feedItem(
          'm1',
          'Олена',
          2,
          'Найсмішніша чашка в офісі',
          likes: 6,
          comments: 2,
          caption: 'Подарунок від племінниці, п’ю з неї щопонеділка',
        ),
        _feedItem('m2', 'Тарас', 2, 'Найсмішніша чашка в офісі', likes: 3),
        _feedItem('m3', 'Марта', 1, 'Вид із вікна', likes: 9, comments: 4),
        _feedItem('o', 'Андрій', 1, 'Вид із вікна', mine: true),
        _feedItem('m4', 'Ігор', 0, 'Тоді і зараз', likes: 1),
        _feedItem('m5', 'Соломія', 0, 'Тоді і зараз', likes: 12, comments: 1),
      ],
      'next': null,
    };
  backend.routes['GET /groups/g1/calendar'] = (_) => {
    'game': null,
    'days': [
      _openDay(0, 'Тоді і зараз', 'Знайди стару річ і її сучасну заміну'),
      _openDay(1, 'Вид із вікна', 'Що ти бачиш, коли відриваєшся від екрана'),
      _openDay(2, 'Найсмішніша чашка', 'Покажи чашку, з якої п’єш каву'),
    ],
    'serverTime': '2026-12-03T08:00:00.000Z',
  };
  final services = await fakeServices(backend);
  final live = fakeGroupLive(
    services,
    progress: GameProgress(
      days: [
        for (var i = 0; i < 3; i++)
          DayProgress(dayIndex: i, done: 3, total: 6, mine: i == 1),
      ],
      currentDay: 2,
      serverTime: DateTime.utc(2026, 12, 3, 8),
    ),
  )..start();
  return Scene(
    FeedView(groupId: 'g1'),
    services: services,
    live: live,
  );
}

/// The whole photo page, title bar included, over a day with one revealed photo.
Future<Scene> photoPageScene() async {
  final item = _feedItem(
    'm1',
    'Олена',
    2,
    'Найсмішніша чашка в офісі',
    likes: 6,
    comments: 1,
    caption: 'Подарунок від племінниці, п’ю з неї щопонеділка',
  );
  final backend = FakeBackend({
    'GET /groups/g1/days/2/submissions': (_) => {
      'dayIndex': 2,
      'revealAt': '2026-12-03T18:00:00.000Z',
      'revealed': true,
      'canSubmit': false,
      'items': [item],
      'total': 1,
      'serverTime': '2026-12-03T19:00:00.000Z',
    },
    'POST /groups/g1/days/2/submissions/m1/view': (_) => null,
    'GET /groups/g1/days/2/submissions/m1/comments': (_) => {
      'items': [
        {
          'id': 'c1',
          'memberId': 'm2',
          'displayName': 'Тарас',
          'text': 'Оце так кружка!',
          'createdAt': '2026-12-03T10:00:00.000Z',
          'mine': false,
          'canEdit': false,
          'canDelete': false,
        },
      ],
    },
  });
  final services = await fakeServices(backend);
  return Scene(
    const PhotoViewerView(groupId: 'g1', dayIndex: 2, memberId: 'm1'),
    services: services,
    live: fakeGroupLive(services),
  );
}

Future<Scene> _viewer() async {
  final services = await fakeServices(FakeBackend({}));
  final item = SubmissionItem.fromJson(
    _feedItem(
      'm1',
      'Олена',
      2,
      'Найсмішніша чашка в офісі',
      likes: 6,
      comments: 2,
    ),
    Uri.parse('http://fake.test'),
  );
  return Scene(
    PhotoViewerBody(
      item: item,
      dayLabel: 'День 3 · Найсмішніша чашка в офісі',
      onReport: (_) async {},
      onHide: (_) async {},
      onDismiss: () async {},
      onImageFailed: () {},
      onLike: (_) async {},
      comments: CommentsLayout(
        title: 'Коментарі',
        list: CommentsList(
          items: [
            CommentItem(
              id: 'c1',
              memberId: 'm2',
              displayName: 'Тарас',
              text: 'Оце так кружка!',
              createdAt: DateTime(2026, 12, 3, 10),
              mine: false,
              canEdit: false,
              canDelete: false,
            ),
            CommentItem(
              id: 'c2',
              memberId: 'o',
              displayName: 'Андрій',
              text: 'Моя краща, але ця теж гарна',
              createdAt: DateTime(2026, 12, 3, 11),
              editedAt: DateTime(2026, 12, 3, 12),
              mine: true,
              canEdit: true,
              canDelete: true,
            ),
          ],
          onDelete: (_) {},
          onEdit: (_, _) async => null,
          now: DateTime(2026, 12, 3, 15, 30),
        ),
        input: CommentInput(
          sending: false,
          error: null,
          onSend: (_) async => true,
        ),
      ),
    ),
    services: services,
    live: fakeGroupLive(services),
  );
}

Future<Scene> _createGroup() async {
  final services = await fakeServices(FakeBackend({}), organizer: true);
  return Scene(const CreateGroupView(), services: services);
}

Future<Scene> _joinPage() async {
  final services = await fakeServices(
    FakeBackend({
      'GET /join/abcdefghijklmnopqrstuv': (_) => {
        'groupName': 'Відділ продажів',
        'memberCount': 12,
        'approveNew': false,
        'language': 'uk',
      },
    }),
  );
  return Scene(
    const JoinView(token: 'abcdefghijklmnopqrstuv'),
    services: services,
  );
}

Future<Scene> _brandRail() async {
  final services = await fakeServices(panelBackend());
  final live = fakeGroupLive(services);
  Widget header(bool extended) => SizedBox(
    width: extended ? 240 : 72,
    child: GroupRailHeader(
      extended: extended,
      live: live,
      loadOwnedGroups: null,
      onOpenGroup: (_) {},
    ),
  );
  return Scene(
    Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.lg,
        children: [header(true), header(false)],
      ),
    ),
    services: services,
    live: live,
  );
}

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
  'feed': feedScene,
  'photo_viewer': _viewer,
  'create_group': _createGroup,
  'join': _joinPage,
  'brand_rail': _brandRail,
};
