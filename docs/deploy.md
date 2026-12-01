# Деплой CommandVibe

## Що вже є

- Firebase-проєкт `commandvibe-ks` (Blaze); Hosting-сайт `commandvibe-ks` → `commandvibe.karavanstudio.dev`.
- Firebase-застосунки: Web, Android `com.karavanstudio.commandvibe` (SHA-256 ключа підпису Google Play), iOS `com.karavanstudio.commandvibe` (Team ID `8RTTR2Y32B`); App Links і Universal Links — `app/web/.well-known`; клієнтські опції — у `app/lib/core/firebase_options.dart` (не секрет).
- Увімкнені API: Cloud Run, Cloud Build, Artifact Registry.

## Перед першим запуском — рішення власника

1. ✅ **Firestore** створено власником 27.11 — база з назвою **`commandvibe`** (не `(default)`); сервер бере назву з `FIRESTORE_DATABASE` (`tool/deploy_api.sh` передає `commandvibe`). Для довідки — як створювалась (у `europe-central2`, регіон незворотний): `firebase firestore:databases:create "(default)" --location=europe-central2 --project commandvibe-ks`, потім `firebase deploy --only firestore:rules,storage --project commandvibe-ks` (правила «заборонено все»).
2. **Секрет** `session-signing-key` (64 випадкові байти, значення ніде не друкувати):
   `openssl rand -base64 64 | tr -d '\n' | gcloud secrets create session-signing-key --project commandvibe-ks --data-file=-`
   і доступ сервісному акаунту Cloud Run: `roles/secretmanager.secretAccessor`.
3. **Перший деплой сервісу**: `FIRST_DEPLOY=1 tool/deploy_api.sh` — створює `commandvibe-api` (europe-central2, `min/max-instances=1`, `--timeout=3600 --concurrency=1000`, App Check `monitor`).

## Контрактні тести Firestore (до першого трафіку)

Репозиторії Firestore перевіряє той самий контрактний набір, що й пам'ять (`server/src/data/repositories.contract.ts`), але лише на емуляторі, якому потрібна Java.
- **Без локальної Java:** GitHub → Actions → `server-firestore-contract` → Run workflow (лише ручний запуск; емулятор з проєктом `demo-commandvibe`, без доступу до справжнього Firebase).
- **Локально з Java 11+:** `tool/firestore_contract.sh`.

## Індекси Firestore (база `commandvibe`)

`firestore.indexes.json` — довідка, а не шлях деплою: секція `firestore` у `firebase.json` без `database` веде в `(default)`. Індекси в базу `commandvibe` ставляться через gcloud, до трафіку на ревізію, що їх потребує:

`gcloud firestore indexes fields update` (SDK 573) не вміє collection-group scope, тому — REST. Список замінює всі індекси поля, тож у ньому і три стандартні collection-scope (зроблено 2026-11-30):

```
# Collection-group запит members.account.uid (AccountRelease, v2.48): без нього Auth-записи учасників не видаляються.
T=$(gcloud auth print-access-token)
F=https://firestore.googleapis.com/v1/projects/commandvibe-ks/databases/commandvibe/collectionGroups/members/fields/account.uid
curl -s -X PATCH -H "Authorization: Bearer $T" -H "Content-Type: application/json" "$F?updateMask=indexConfig" -d '{"indexConfig":{"indexes":[
  {"queryScope":"COLLECTION","fields":[{"fieldPath":"account.uid","order":"ASCENDING"}]},
  {"queryScope":"COLLECTION","fields":[{"fieldPath":"account.uid","order":"DESCENDING"}]},
  {"queryScope":"COLLECTION","fields":[{"fieldPath":"account.uid","arrayConfig":"CONTAINS"}]},
  {"queryScope":"COLLECTION_GROUP","fields":[{"fieldPath":"account.uid","order":"ASCENDING"}]}]}}'
curl -s -H "Authorization: Bearer $T" "$F"   # state: READY
```

Перевірка на candidate-ревізії: у логах `commandvibe-api` немає `account record kept: 9` (`FAILED_PRECONDITION`).

## Cloud Scheduler для `/internal/tick` (кроки власника, один раз)

Раз на хвилину Scheduler викликає `POST /internal/tick`, щоб дні відкривалися вчасно, навіть коли ніхто не відкрив застосунок. Сервіс перевіряє OIDC-токен сам (`--allow-unauthenticated` лишається), тож ролі `run.invoker` не потрібно. Без цих кроків `/internal/tick` відповідає `404`, а гра просувається при читаннях календаря й «Сьогодні».

```
gcloud services enable cloudscheduler.googleapis.com --project commandvibe-ks
gcloud iam service-accounts create commandvibe-scheduler --display-name "CommandVibe tick" --project commandvibe-ks
gcloud scheduler jobs create http commandvibe-tick \
  --project commandvibe-ks --location europe-central2 --schedule "* * * * *" --time-zone Etc/UTC \
  --uri https://commandvibe-api-889388170734.europe-central2.run.app/internal/tick --http-method POST \
  --oidc-service-account-email commandvibe-scheduler@commandvibe-ks.iam.gserviceaccount.com \
  --oidc-token-audience https://commandvibe-api-889388170734.europe-central2.run.app
```

Перевірка: `gcloud scheduler jobs run commandvibe-tick --project commandvibe-ks --location europe-central2`, далі в логах Cloud Run — `POST /internal/tick 201`. Якщо `europe-central2` для Scheduler недоступний (`gcloud scheduler locations list`), візьміть найближчий регіон: на роботу це не впливає.

Змінні `TICK_AUDIENCE` і `TICK_INVOKER` вже передає `tool/deploy_api.sh`.

## Сховище фото

Фото лежать в окремому бакеті `gs://commandvibe-ks-photos` (europe-central2, uniform access, заборона публічного доступу, `--soft-delete-duration=0`). Бакет і роль `roles/storage.objectUser` для `889388170734-compute@developer.gserviceaccount.com` уже створено (27.11, хабом). Для довідки, як це відтворити:

```
gcloud storage buckets create gs://commandvibe-ks-photos --project commandvibe-ks \
  --location europe-central2 --uniform-bucket-level-access --public-access-prevention \
  --soft-delete-duration=0
gcloud storage buckets add-iam-policy-binding gs://commandvibe-ks-photos \
  --member "serviceAccount:889388170734-compute@developer.gserviceaccount.com" --role roles/storage.objectUser
```

- `--soft-delete-duration=0` обов'язково: інакше GCS тримає видалені фото ще 7 днів, всупереч обіцянці видалення.
- Роль видано лише на бакет, не на проєкт.
- Сервер читає назву з `PHOTOS_BUCKET` (її передає `tool/deploy_api.sh`); без неї за `STORAGE=firestore` він не стартує.
- Пам'ять Cloud Run піднято до 1 ГіБ (`--memory=1Gi --cpu=1`): дві обробки фото 48 Мп йдуть одночасно, а екземпляр один.
- Окрему `storage.rules` для цього бакета не потрібно: сервер ходить через Admin SDK, клієнти до бакета напряму не звертаються.

Контрактні тести Storage йдуть разом із Firestore (`tool/firestore_contract.sh` або workflow `server-firestore-contract`).

## Пуші (кроки власника в консолях, один раз)

Без цих кроків застосунок працює, але пуші не доходять (сповіщення в дзвіночку працюють завжди).

1. **iOS — APNs-ключ.** Apple Developer → Keys → новий ключ з Apple Push Notifications service (`.p8`); у Firebase `commandvibe-ks` → Project settings → Cloud Messaging → iOS app → завантажити `.p8` із Key ID і Team ID `8RTTR2Y32B`. У Identifiers → App ID `com.karavanstudio.commandvibe` увімкнути Push Notifications.
2. **Веб — VAPID.** Firebase → Cloud Messaging → Web Push certificates → згенерувати пару; публічну частину передати для збірки: `flutter build web --release --dart-define=API=… --dart-define=VAPID_KEY=<публічний ключ>`. Без ключа веб-картка налаштувань пише «Пуші для вебу ще не налаштовано».
3. **Сервер.** У проєкті `commandvibe-ks` має бути ввімкнено Firebase Cloud Messaging API (v1); сервісний акаунт Cloud Run має право надсилати (роль Firebase Cloud Messaging API Admin або Editor).
4. **Перевірка (ручна, кінець хвилі):** увійти на пристрої → дозволити сповіщення в «Я» → токен іде в `PUT /me/push-token` → другий учасник коментує фото → на закритому застосунку приходить пуш → тап відкриває стрічку. На iPhone веб — лише для гри, доданої на головний екран.

## Telegram-бот і Mini App (кроки власника/хаба)

Токен бота — у Secret Manager `commandvibe-ks` як `telegram-bot-token` (значення ніде не друкуємо). Без нього бот і маршрути `/auth/telegram`, `/groups/:id/telegram/link-code` відповідають `404`.

1. Другий секрет — випадковий рядок для вебхука `telegram-webhook-secret` (1–256 символів `A–Z a–z 0-9 _ -`, інакше `setWebhook` відхилить; роль `secretAccessor` для сервісного акаунта Cloud Run).
2. Cloud Run: до `tool/deploy_api.sh` додати `--set-secrets=TELEGRAM_BOT_TOKEN=telegram-bot-token:latest,TELEGRAM_WEBHOOK_SECRET=telegram-webhook-secret:latest`.
3. Після деплою (трафік на нову ревізію): `tool/telegram_set_webhook.sh` — реєструє вебхук `…/telegram/webhook` із секретом; відповідь має бути `HTTP 200`.
4. @BotFather: ім'я/опис бота; `/setcommands` → `connect — прив'язати чат групи`; Mini App — `/newapp` із URL `https://commandvibe.karavanstudio.dev/`; дозволити додавати бота в групи (`/setjoingroups`) і вимкнути privacy mode не потрібно — команда `/connect` адресна.
5. Прив'язка чату групи: організатор у застосунку просить код (`POST /groups/:id/telegram/link-code`, діє 15 хв) → додає бота в чат групи → пише там `/connect <код>`. Бот відповідає «Готово!» і далі пише про відкриття дня й розкриття фото (не вночі).
Обмеження: те, що випало на 22:00–08:00 за часом групи, бот надсилає о 08:00; якщо чат стане супергрупою, потрібно прив'язати його знову (`/connect`). `/connect@ІншийБот` бот ігнорує (`TELEGRAM_BOT_USERNAME=CommandVibe_bot` у `tool/deploy_api.sh`).
6. Mini App: посилання `t.me/<бот>/<app>?startapp=<код запрошення>`; клієнт передає `initData` у `POST /auth/telegram` (для нового учасника — `POST /join` із `telegram.initData`; для того, хто вже грає з PIN, — `POST /join/returning` із `telegram.initData`, тоді правильний PIN прив'язує Telegram).

## Upload-ключ Android

Ключ лежить у проєкті під `.gitignore`, як у duval/medvibe (рішення власника 30.11): `app/android/upload-keystore.jks` і `app/android/key.properties` (`chmod 600`, обидва перевірено `git check-ignore`). Без `key.properties` `flutter build appbundle|apk --release` зупиняється з повідомленням; debug-збірки ключа не потребують. Інший шлях — змінна `COMMANDVIBE_KEY_PROPERTIES`. Резервна копія `.jks` і паролі — у власника.

`key.properties` (значення паролів ніде не друкувати):
```properties
storeFile=upload-keystore.jks
storePassword=<пароль сховища>
keyAlias=upload
keyPassword=<пароль ключа>
```
`storeFile` — відносно теки з `key.properties`, або `~/…`.

- **SHA у Firebase:** upload-ключ (SHA1 `9E:1C:53:…:C4:D2:96`, SHA256 `EC:28:C4:3A:…:3B:38:4D:DC`) додано 30.11; Firebase створив під нього Android OAuth-клієнт. `google-services.json` застосунку не потрібен: Firebase стартує з `firebase_options.dart`, вхід Google — через `serverClientId`.
- **Після першого завантаження в Play** (хаб/власник): Play Console → App integrity → SHA-1 і SHA-256 **ключа Play App Signing** → `firebase apps:android:sha:create 1:889388170734:android:0936be4b6e199318cce2ff <SHA> --project commandvibe-ks`. Без цього вхід Google у версії з Play не працює.
- **Збірка:** `cd app && flutter build appbundle --release --dart-define=API=https://commandvibe-api-889388170734.europe-central2.run.app`. Перевірка підпису: `"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool" -printcert -jarfile build/app/outputs/bundle/release/app-release.aab | grep SHA1` → `9E:1C:53:…` (перевірено 30.11).

## Звичайний цикл

1. `tool/deploy_api.sh` → ревізія `candidate` без трафіку; друкує її URL.
2. Перевірки: `curl <url>/health`; workflow `server-firestore-contract` зелений; на тестовій групі `POST …/submission` з фото з GPS → відкрити посилання з відповіді й переконатися, що в файлі немає метаданих; `API=<url> CHANNEL=candidate tool/deploy_web_preview.sh` → preview-канал; наскрізний сценарій (`spike/e2e/run.mjs`-подібний, з посиланням каналу).
3. Трафік на ревізію — після перевірок і з дозволу (CLAUDE.md проєкту): `gcloud run services update-traffic commandvibe-api --to-tags candidate=100 --region europe-central2 --project commandvibe-ks`.
4. Веб на живий сайт — `tool/deploy_web.sh` (збирає з `--dart-define=API=<прод>`, відмовляє, якщо в збірці лишився `localhost:3000`, деплоїть і порівнює md5). Збірка без `API` дивиться на `localhost:3000` — 01.12 так зламали живий сайт на ~1 год.

## Hosting

`firebase.json`: `/j/**` → Cloud Run `commandvibe-api` (сторінка запрошення з OG-тегами), решта → `index.html`. Вхід Google іде через домен сторінки (`authDomain` = домен Hosting), тож кожен домен додається в OAuth-клієнт як redirect URI `https://<домен>/__/auth/handler` і в Firebase Authorized domains.


## Ключ посилань-запрошень (`invite-link-key`)

Токен запрошення групи = HMAC(`INVITE_LINK_KEY`, groupId + лічильник скидань). Секрет `invite-link-key` у Secret Manager підключено до Cloud Run **версією** (`invite-link-key:1`), не `latest`. Ключ **незмінний**: нова версія або інше значення ламає посилання й надруковані QR усіх груп одразу (сервер відповідатиме 410, а «Запросити» запропонує нове посилання), тож заміна ключа дорівнює масовому скиданню. Без ключа на Cloud Run сервер не стартує. Скинути посилання однієї групи можна кнопкою «Створити нове посилання» (лічильник +1, хто й коли — у `inviteResets` і в журналі `invite.reset`).
