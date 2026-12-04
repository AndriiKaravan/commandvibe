# Експлуатація CommandVibe: логи, метрики, сигнали, API-ключі

Проєкт Google Cloud `commandvibe-ks`, сервіс Cloud Run `commandvibe-api` (europe-central2).

## Логи

Кожен рядок сервера на Cloud Run — JSON (`server/src/common/observability.ts`):

| Поле | Що це |
|---|---|
| `severity` | INFO / WARNING / ERROR / CRITICAL — Cloud Logging фарбує й фільтрує за ним |
| `message` | Текст або назва події |
| `event` | Назва події для метрик: `request`, `tick`, `tick_step_failed`, `retention_failed`, `video_failed`, `video_rendered`, `telegram_send_failed` |
| `requestId` | Id запиту; той самий клієнт отримує в заголовку відповіді `x-request-id` |
| `logging.googleapis.com/trace` | Трасування запиту — Logs Explorer групує за ним усі рядки одного запиту |
| `route`, `status`, `durationMs` | Для `request`: шаблон маршруту (`/groups/:id/today`, ніколи не сирий шлях), статус, тривалість |
| `group` | 12 символів SHA-256 від id групи: щоб стежити за однією групою, без самого id |

Персональних даних у логах немає: ні імен, ні текстів, ні токенів, ні id учасників; від помилок — лише назва (`error.name`).

### Як знайти збій

1. Користувач каже, що «не вийшло» → попросіть час і, якщо можна, `x-request-id` (у вебі — DevTools → Network → заголовок відповіді).
2. Logs Explorer: `resource.type="cloud_run_revision" resource.labels.service_name="commandvibe-api" jsonPayload.requestId="<id>"` → рядок `request` зі статусом і всі рядки цього запиту (кнопка «Show trace»).
3. Без id: `jsonPayload.event="request" jsonPayload.status>=500` за потрібний проміжок, далі за `trace`.
4. Проблема однієї групи: `jsonPayload.group="<тег>"`. Тег групи: `node -e "console.log(require('crypto').createHash('sha256').update('<groupId>').digest('hex').slice(0,12))"`.

## Метрики (log-based, створено на живому)

Конфіги — `ops/metrics/*.yaml`; створення: `gcloud logging metrics create <name> --config-from-file=ops/metrics/<name>.yaml --project commandvibe-ks`.

| Метрика | Що означає | Норма |
|---|---|---|
| `cv_http_5xx` (мітка `route`) | Відповіді 5xx | 0; кілька поодиноких — перевірити `route` |
| `cv_request_latency` | Тривалість запитів, мс | p95 < 500 мс; `/final/video` — до 60 с, це нормально |
| `cv_tick_duration` | Тривалість щохвилинного тіку, мс | ~1–2 с на 200 груп (навантажувальний тест); > 60 с — тіки накладаються |
| `cv_tick_step_failed` (мітка `step`) | Крок тіку впав: reminders, retention, chat_queue, santa | 0 |
| `cv_retention_failed` | Автостирання групи не вдалося | 0 — інакше дані живуть довше, ніж обіцяє політика |
| `cv_video_failed` | Фінальне відео не зібралося | 0; причини — ffmpeg, пам'ять, бакет |
| `cv_telegram_send_failed` | Telegram не прийняв повідомлення (поле `status`: 429 ліміт, 401 токен, 403 бота вилучили, 0 мережа) | поодинокі 403 — нормально |

## Сигнали (підготовлено, НЕ створено)

Конфіги — `ops/alerts/*.yaml`, `notificationChannels` порожні: канали (email/телефон) і витрати — рішення власника.

| Сигнал | Поріг |
|---|---|
| `http-5xx` | > 5 відповідей 5xx за 5 хв |
| `tick-missing` | жодного тіку 5 хв (Scheduler або ревізія) |
| `tick-slow` | p95 тіку > 30 с протягом 15 хв |
| `tick-step-failed` | будь-який упалий крок за 15 хв |
| `retention-failed` | будь-яка помилка автостирання за 1 год |
| `video-failed` | > 2 невдалих відео за 1 год |
| `telegram-failing` | > 20 невдалих надсилань за 15 хв |

Створити, коли власник вирішить (спершу канал):
```
gcloud beta monitoring channels create --display-name="CommandVibe owner" --type=email \
  --channel-labels=email_address=<адреса> --project commandvibe-ks
# id каналу вписати в notificationChannels кожного файла, потім:
for f in ops/alerts/*.yaml; do gcloud alpha monitoring policies create --policy-from-file="$f" --project commandvibe-ks; done
```
Також варто (за бажанням власника) uptime check на `https://commandvibe-api-889388170734.europe-central2.run.app/health`.

## Клієнт

- Android/iOS: Crashlytics через ks_core `Telemetry.install`.
  API Crashlytics (`firebasecrashlytics.googleapis.com`) увімкнено (2026-11-30). На Android немає Gradle-плагіна Crashlytics; чи стартує збірка й чи доходять звіти — перевірити на справжньому пристрої до релізу.
- Веб: помилки фреймворку й неперехоплені помилки йдуть у консоль і, лише за згодою на аналітику, у GA4 як подія `app_exception` без параметрів.

## Sign in with Apple: відкликання (2026-12-04)

- Ключ Sign in with Apple (`.p8`, Key ID, Team ID `8RTTR2Y32B`) **уже налаштовано** у Firebase `commandvibe-ks` → Authentication → Sign-in method → Apple → «OAuth code flow configuration». Новий ключ не потрібен, Secret Manager не використовується.
- Збірка 1.0.0 (10)+: видалення акаунта організатора на iOS спершу перепитує вхід Apple і відкликає токен (`revokeTokenWithAuthorizationCode`, `app/lib/core/platform/apple_sign_in_revoke.dart`). Якщо відкликання не вдалось — видалення все одно йде далі (лог `dart:developer`).
- Ручна перевірка на iPhone: видалити акаунт Apple-організатора → підтвердити вхід → Налаштування → Apple ID → «Вхід через Apple» — CommandVibe там більше немає.

## App Check (стан консолей, 2026-11-30)

- Firebase App Check API (`firebaseappcheck.googleapis.com`) увімкнено.
- **iOS — з боку консолей готово:** App Attest зареєстровано у Firebase App Check (`appAttestConfig`, TTL токена 3600 с), App ID `com.karavanstudio.commandvibe` має capability App Attest. DeviceCheck навмисно не реєструємо (ліміт ключів Apple; мінімальна iOS 15 і так підтримує App Attest). Клієнт з ks_core має запасний DeviceCheck — на справжньому iPhone він не спрацює, а на симуляторі дасть `invalid` у логах, що в `monitor` нічого не блокує.
- **Android:** Play Integrity — за `docs/release.md` («Meets basic device integrity» у Play Console — власник).
- **Веб (ks_core v0.10.0, 30.11):** токен App Check іде з кожним запитом (`appCheckTokenSource()` з `AppConfig.recaptchaSiteKey`), запити несуть `X-App-Platform: web`. На preview перевірено: токен валідний (RS256, `sub` = веб-застосунок). Ключ сайту reCAPTCHA Enterprise (публічний): `6Lf8rTkuAAAAAPYUKjDvzV-jszfT1FgVcwtpZqcy`, домени `commandvibe.karavanstudio.dev`, `commandvibe-ks.web.app`, `commandvibe-ks.firebaseapp.com`. Записано в `AppConfig.recaptchaSiteKey` (`--dart-define=RECAPTCHA_SITE_KEY=` з порожнім значенням — без ключа). Домену preview-каналів `commandvibe-ks--*.web.app` у ключі немає, але 30.11 на preview токен видано й він валідний — перевірка домену зараз не блокує; якщо власник увімкне її суворо, preview треба додати в домени ключа. Debug-збірка вебу бере debug-провайдер (токен реєструє власник). Запис `outcome: verified, platform: web` у логах бекенду з'являється на маршрутах із сесією (`/join/:token` публічний, guard його не логує).
- Сервер: `APP_CHECK_MODE=monitor`. Перевірено логами (2026-11-30): за 3 дні лише `outcome: 'missing'` (веб і запити без токена), жодного `invalid`/`error`. Логи JSON: шукати `jsonPayload.message:"app_check"`.
- **Ще не перевірено:** `outcome: 'verified'` з iPhone і Android — ручна перевірка в кінці хвилі (`docs/launch-checklist.md`). Пошук у логах: `textPayload:"outcome"` у сервісі `commandvibe-api`.

## API-ключі

Ключі Firebase публічні за задумом (вшиті в застосунки), але кожен варто обмежити: Google Cloud Console → APIs & Services → Credentials → ключ → Application restrictions і API restrictions. Робить власник.

Google-вхід іде через OAuth-клієнти, не через ці ключі. Аналітика (GA4 / Google Analytics for Firebase) і push-доставка FCM з сервера ключів не потребують.

| Ключ (Credentials) | Де вшито | Application restriction | API restrictions (лише ці) |
|---|---|---|---|
| **Browser key** (`…JeJs`, uid 1168b255…) | веб: `app/lib/core/app_config.dart`, `app/web/firebase-messaging-sw.js` | HTTP referrers: `https://commandvibe.karavanstudio.dev/*`, `https://commandvibe-ks.web.app/*`, `https://commandvibe-ks.firebaseapp.com/*`, `https://commandvibe-ks--*.web.app/*` (preview), за потреби розробки `http://localhost:*/*` | Identity Toolkit API, Token Service API, Firebase Installations API, FCM Registration API, Firebase App Check API (веб App Check з ks_core v0.10.0) |
| **Android key** (`…OXtk`, uid 94ddb12d…) | `app/lib/core/firebase_options.dart` (android) | Android apps: `com.karavanstudio.commandvibe` + SHA-1 upload-ключа **і** SHA-1 ключа підпису Google Play (Play Console → App integrity) | Identity Toolkit API, Token Service API, Firebase Installations API, FCM Registration API, Firebase App Check API, Firebase Crashlytics API |
| **iOS key** (`…54ZE`, uid 7d348dd8…) | `app/lib/core/firebase_options.dart` (ios) | iOS apps: bundle id `com.karavanstudio.commandvibe` | Identity Toolkit API, Token Service API, Firebase Installations API, FCM Registration API, Firebase App Check API, Firebase Crashlytics API |

Firebase App Check API і Firebase Crashlytics API увімкнено (2026-11-30). Обмеження ключів — після SHA ключа Play App Signing, перед першим релізом у стори; робить хаб через API (рішення власника 30.11).

reCAPTCHA Enterprise API в обмеженнях жодного ключа не потрібен: скрипт reCAPTCHA (`www.google.com/recaptcha/enterprise.js`) працює за ключем сайту, а обмін його токена на токен App Check іде через Firebase App Check API. Android (Play Integrity) і iOS (App Attest) теж обмінюють атестацію через Firebase App Check API — він уже в їхніх рядках. Після обмеження — перевірити вхід організатора (Google/Apple), push і вхід учасника на вебі, Android, iOS.
