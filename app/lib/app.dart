import 'package:commandvibe/core/onboarding/onboarding.dart';
import 'package:commandvibe/core/theme/telegram_theme.dart';
import 'package:commandvibe/core/locale/app_language.dart';
import 'dart:async';

import 'package:commandvibe/core/analytics/app_analytics.dart';
import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/core/api/api_http_client.dart';
import 'package:commandvibe/core/platform/telegram_launch.dart';
import 'package:commandvibe/core/analytics/consent_banner.dart';
import 'package:commandvibe/core/app_config.dart';
import 'package:commandvibe/core/platform/first_launch.dart';
import 'package:commandvibe/core/platform/invite_link_source.dart';
import 'package:commandvibe/core/platform/observed_session_store.dart';
import 'package:commandvibe/core/platform/organizer_sign_in.dart';
import 'package:commandvibe/core/platform/photo_source.dart';
import 'package:commandvibe/core/platform/session_store.dart';
import 'package:commandvibe/core/push/app_push.dart';
import 'package:commandvibe/core/push/push_navigation.dart';
import 'package:commandvibe/core/realtime/realtime_provider.dart';
import 'package:commandvibe/core/router.dart';
import 'package:commandvibe/core/services_scope.dart';
import 'package:commandvibe/core/onboarding/app_tutorial_host.dart';
import 'package:commandvibe/core/platform/page_reload.dart';
import 'package:commandvibe/core/update/build_watch.dart';
import 'package:commandvibe/core/update/http_build_probe.dart';
import 'package:commandvibe/core/update/new_version_banner.dart';
import 'package:commandvibe/core/telemetry_setup.dart';
import 'package:commandvibe/core/tab_links.dart';
import 'package:commandvibe/core/theme/app_theme.dart';
import 'package:commandvibe/core/theme/app_theme_mode.dart';
import 'package:commandvibe/core/theme/glass_panel.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:ks_core/ks_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

AppServices createPlatformServices({
  required AppAnalytics analytics,
  AppLanguage? language,
  AppThemeMode? themeMode,
  TutorialController? tutorials,
}) {
  final sessions = ObservedSessionStore(SessionStore.platform());
  late final RealtimeClient realtime;
  final httpClient = apiHttpClient();
  final sessionEnded = ValueNotifier<bool>(false);
  final api = ApiClient(
    onSessionRejected: () => sessionEnded.value = true,
    baseUri: AppConfig.apiUri,
    sessionStore: sessions,
    client: httpClient,
    realtimeSessionId: () => realtime.sessionId,
  );
  realtime = createRealtimeClient(api: api);
  return AppServices(
    sessionEnded: sessionEnded,
    sessions: sessions,
    api: api,
    realtime: realtime,
    inviteLinks: InviteLinkSource.platform(),
    photos: PhotoSource.platform(),
    organizerSignIn: OrganizerSignIn.platform(),
    push: AppPush.platform(
      api: api,
      sessions: sessions,
      httpClient: httpClient,
    ),
    analytics: analytics,
    telegram: pageTelegramLaunch.launch,
    language: language,
    themeMode: themeMode,
    tutorials: tutorials,
  );
}

class CommandVibeApp extends StatefulWidget {
  const CommandVibeApp({
    super.key,
    required this.services,
    required this.router,
  });

  static Future<CommandVibeApp> create() async {
    final prefs = await SharedPreferences.getInstance();
    // First of all, before anything below writes a preference of its own.
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      await forgetLeftoverSession(
        prefs,
        SessionStore.platform(),
        OrganizerSignIn.platform(),
      );
    }
    final analytics = AppAnalytics.load(const FirebaseAnalyticsPort(), prefs);
    if (kIsWeb) {
      // The web has no Crashlytics: an error only counts, and only with consent (log checks it).
      crashSink = webCrashSinkFor(analytics);
    }
    final language = AppLanguage.load(prefs);
    final themeMode = AppThemeMode.load(prefs);
    // Bubble texts are fixed at start, in the language the person sees now.
    final tutorialLanguage =
        (language.value ?? WidgetsBinding.instance.platformDispatcher.locale)
            .languageCode;
    final services = createPlatformServices(
      analytics: analytics,
      language: language,
      themeMode: themeMode,
      tutorials: TutorialController(
        catalog: onboardingCatalog(tutorialLanguage),
        installedBuild: 1,
      ),
    );
    final initial = await initialLocation(
      services.sessions,
      await services.inviteLinks.initialToken(),
    );
    services.realtime.start();
    services.push.start();
    return CommandVibeApp(
      services: services,
      router: createRouter(sessions: services.sessions, initial: initial),
    );
  }

  final AppServices services;
  final GoRouter router;

  @override
  State<CommandVibeApp> createState() => _CommandVibeAppState();
}

class _CommandVibeAppState extends State<CommandVibeApp> {
  StreamSubscription<String>? _links;
  PushNavigation? _pushNavigation;
  BuildWatch? _buildWatch;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      // A tab left open across a deploy keeps running old code; this tells the person.
      _buildWatch = BuildWatch(HttpBuildProbe(http.Client(), Uri.base))
        ..start();
    }
    _pushNavigation = PushNavigation(
      widget.services.push.service.opened,
      go: (route) => widget.router.go(freshLink(route)),
      onReturn: () =>
          widget.services.analytics.log(AnalyticsEvent.reminderOpened),
      session: () async {
        final session = await widget.services.sessions.read();
        return session == null
            ? null
            : (memberGroupId: session.isOrganizer ? null : session.groupId);
      },
    );
    // A link tapped while the app is open (App Links / Universal Links).
    _links = widget.services.inviteLinks.tokens.listen(
      (token) => widget.router.go(
        Uri(path: '/join', queryParameters: {'t': token}).toString(),
      ),
    );
  }

  @override
  void dispose() {
    _links?.cancel();
    _buildWatch?.dispose();
    unawaited(_pushNavigation?.dispose());
    unawaited(widget.services.push.dispose());
    widget.services.realtime.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final language = widget.services.language;
    return ServicesScope(
      services: widget.services,
      child: ListenableBuilder(
        listenable: Listenable.merge([?language, ?widget.services.themeMode]),
        builder: (context, _) => MaterialApp.router(
          themeMode: widget.services.themeMode?.value ?? ThemeMode.system,
          locale: language?.value,
          title: 'CommandVibe',
          // Inside Telegram the game wears the chat app's colours.
          theme: switch (widget.services.telegram?.theme) {
            final colors? => telegramTheme(colors),
            null => AppTheme.light(),
          },
          darkTheme: switch (widget.services.telegram?.theme) {
            final colors? => telegramTheme(colors),
            null => AppTheme.dark(),
          },
          routerConfig: widget.router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          // Ukrainian first: the first groups are Ukrainian; English follows the device.
          localeResolutionCallback: (locale, supported) => supported.firstWhere(
            (s) => s.languageCode == locale?.languageCode,
            orElse: () => const Locale('uk'),
          ),
          builder: (context, child) => GlassBackground(
            // A TV in a meeting room has nobody to answer the consent question.
            child: ValueListenableBuilder<RouteInformation>(
              valueListenable: widget.router.routeInformationProvider,
              builder: (context, route, _) => ConsentFrame(
                analytics: widget.services.analytics,
                hidden: route.uri.path.startsWith('/screen/'),
                child: Stack(
                  children: [
                    switch (widget.services.tutorials) {
                      final tutorials? => AppTutorialHost(
                        controller: tutorials,
                        language: Localizations.localeOf(context).languageCode,
                        child: child,
                      ),
                      null => child ?? const SizedBox.shrink(),
                    },
                    if (_buildWatch case final watch?)
                      NewVersionBanner(watch: watch, onReload: reloadPage),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
