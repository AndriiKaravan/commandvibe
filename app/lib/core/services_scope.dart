import 'package:commandvibe/core/locale/app_language.dart';
import 'package:commandvibe/core/theme/app_theme_mode.dart';
import 'package:commandvibe/features/final/data/final_repository.dart';
import 'package:commandvibe/features/screen/data/screen_repository.dart';
import 'package:commandvibe/features/prizes/data/prizes_repository.dart';
import 'package:commandvibe/features/santa/data/santa_repository.dart';
import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/platform/telegram_launch.dart';
import 'package:commandvibe/features/join/data/telegram_sign_in.dart';
import 'package:commandvibe/features/groups/data/retention_repository.dart';
import 'package:commandvibe/features/groups/data/telegram_link_repository.dart';
import 'package:commandvibe/core/platform/invite_link_source.dart';
import 'package:commandvibe/core/push/app_push.dart';
import 'package:commandvibe/core/platform/link_opener.dart';
import 'package:commandvibe/core/platform/organizer_sign_in.dart';
import 'package:commandvibe/core/platform/photo_source.dart';
import 'package:commandvibe/core/platform/observed_session_store.dart';
import 'package:commandvibe/features/calendar/data/calendar_repository.dart';
import 'package:commandvibe/features/comments/data/comments_repository.dart';
import 'package:commandvibe/features/reports/data/blocks_repository.dart';
import 'package:commandvibe/features/feed/data/feed_repository.dart';
import 'package:commandvibe/features/groups/data/chat_webhook_repository.dart';
import 'package:commandvibe/features/groups/data/groups_repository.dart';
import 'package:commandvibe/features/join/data/join_repository.dart';
import 'package:commandvibe/features/likes/data/likes_repository.dart';
import 'package:commandvibe/features/notifications/data/notifications_repository.dart';
import 'package:commandvibe/features/photos/data/photos_repository.dart';
import 'package:commandvibe/features/points/data/points_repository.dart';
import 'package:commandvibe/features/progress/data/progress_repository.dart';
import 'package:commandvibe/features/account/data/account_linker.dart';
import 'package:commandvibe/features/jokers/data/jokers_repository.dart';
import 'package:commandvibe/features/standings/data/standings_repository.dart';
import 'package:commandvibe/features/today/data/today_repository.dart';
import 'package:commandvibe/features/organizer_auth/data/organizer_auth_repository.dart';
import 'package:commandvibe/features/repeat/data/repeat_repository.dart';
import 'package:flutter/widgets.dart';
import 'package:ks_core/ks_core.dart';

/// App-wide services, wired by hand (constructor injection, no DI framework).
class AppServices {
  AppServices({
    required this.sessions,
    required this.api,
    required this.realtime,
    required this.inviteLinks,
    required this.photos,
    required this.organizerSignIn,
    required this.push,
    required this.analytics,
    this.links = const UrlLauncherOpener(),
    this.telegram,
    this.language,
    this.themeMode,
    this.tutorials,
    this.sessionEnded,
  });

  /// Set when the server ended the session, so the start screen can say why the person is there.
  final ValueNotifier<bool>? sessionEnded;

  /// The onboarding bubbles; absent in tests that do not need them.
  final TutorialController? tutorials;

  /// The person's language choice; absent in tests that do not need it.
  final AppLanguage? language;

  /// The person's light/dark choice; absent in tests that do not need it.
  final AppThemeMode? themeMode;

  final ObservedSessionStore sessions;
  final ApiClient api;
  final RealtimeClient realtime;
  final InviteLinkSource inviteLinks;
  final PhotoSource photos;
  final OrganizerSignIn organizerSignIn;
  final AppPush push;
  final AppAnalytics analytics;
  final LinkOpener links;

  /// Set when the page was opened as a Telegram Mini App.
  final TelegramLaunch? telegram;

  late final JoinRepository join = ApiJoinRepository(
    api,
    sessions,
    analytics,
    telegram,
  );
  late final TelegramSignIn telegramSignIn = TelegramSignIn(
    api,
    sessions,
    telegram,
  );
  late final TelegramLinkRepository telegramLink = ApiTelegramLinkRepository(
    api,
  );
  late final GroupsRepository groups = ApiGroupsRepository(api);
  late final ChatWebhookRepository chatWebhooks = ApiChatWebhookRepository(api);
  late final RetentionRepository retention = ApiRetentionRepository(api);
  late final CalendarRepository calendar = ApiCalendarRepository(api);
  late final TodayRepository today = ApiTodayRepository(api);
  late final PhotosRepository photoSubmissions = ApiPhotosRepository(
    api,
    analytics,
  );
  late final FeedRepository feed = ApiFeedRepository(api);
  late final LikesRepository likes = ApiLikesRepository(api, analytics);
  late final CommentsRepository comments = ApiCommentsRepository(
    api,
    analytics,
  );
  late final BlocksRepository blocks = ApiBlocksRepository(api);
  late final NotificationsRepository notifications = ApiNotificationsRepository(
    api,
  );
  late final PointsRepository points = ApiPointsRepository(api);
  late final SantaRepository santa = ApiSantaRepository(api);
  late final PrizesRepository prizes = ApiPrizesRepository(api);
  late final ScreenRepository screen = ApiScreenRepository(api);
  late final FinalRepository finals = ApiFinalRepository(api);
  late final ProgressRepository progress = ApiProgressRepository(api);
  late final StandingsRepository standings = ApiStandingsRepository(api);
  late final JokersRepository jokers = ApiJokersRepository(api);
  late final RepeatRepository repeat = ApiRepeatRepository(api, sessions);
  late final MemberAccountApi memberAccount = ApiMemberAccount(api, sessions);
  late final AccountLinker accountLinker = AccountLinker(
    organizerSignIn,
    memberAccount,
    PrefsPendingAccountStore(),
  );
  late final OrganizerAuthRepository organizerAuth = ApiOrganizerAuthRepository(
    api,
    sessions,
    organizerSignIn,
  );
}

class ServicesScope extends InheritedWidget {
  const ServicesScope({
    super.key,
    required this.services,
    required super.child,
  });

  final AppServices services;

  static AppServices of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ServicesScope>()!.services;

  @override
  bool updateShouldNotify(ServicesScope oldWidget) =>
      services != oldWidget.services;
}
