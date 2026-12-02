# CommandVibe — Project Overview

**Дата оновлення:** 2026-12-02
**Версія документа:** 3.12 (напис і замок на закритому фото — на власній напівпрозорій підкладці (читаються й на білому фото); лінію під розмитою шапкою прибрано; збірка 1.0.0+8 для перевірки на iPhone; раніше 3.11: «Стрічка» як в Instagram: фото на всю ширину 4:3, розмита шапка (`glassAppBar`) на вкладках і сторінці фото, фільтри в меню ⋮ шапки + чип активного фільтра, смужку «Завдання дня» прибрано; сторінка фото: фото на всю ширину в оригінальних пропорціях, рядок автора над ним; раніше 3.10: скриншоти сторів перезнято: «Стрічка», фото, «Календар» із блоком дня, «Рейтинг», UA/EN, усі п’ять розмірів; `tool/store_screenshots.mjs` оновлено; раніше 3.09: джерело фото — «Знято камерою» / «З галереї» — інформаційний пункт у меню ⋮; позначки «Знято раніше…» і «Не за правилом» лишаються під фото; збірка 1.0.0+7; раніше 3.08: клавіатура: банер згоди ховається, поки набирають (висота клавіатури не рахується двічі); на «Новій групі» кнопка створення закріплюється над клавіатурою (`GlassPage.footer`); раніше 3.07: iOS: після перевстановлення (порожні налаштування) застаріла сесія з Keychain і Firebase-вхід очищаються при першому запуску (`forgetLeftoverSession`); оновлення сесію зберігає; раніше 3.06: інвайт на пристрої з організатором: «До групи» або «До своїх груп» і «Вийти й приєднатися як учасник» з підтвердженням → форма приєднання; збірка 1.0.0+6; раніше 3.05: організатор без груп не застрягає на «Новій групі»: «Назад» і «Вийти з акаунта» з підтвердженням там і в «Моїх групах»; вихід скидає й Google/Apple-вхід; раніше 3.04: «Стрічка» — перша вкладка (перший екран групи) зі смужкою «Завдання дня» → «Календар»; екран фото: рядок ♡ · 👁 N · ⋮ (приховати з фіналу, модерація в меню), факти про фото під ним, поле коментаря закріплене внизу; раніше 3.03: вкладку «Сьогодні» прибрано: завдання дня, «Виконати», фото, хід дня й напис «Джокери: n →» — угорі «Календаря»; джокери й події — у «Рейтингу»; перший екран групи — «Календар», `/g/:id/today` перенаправляється; на «Стрічку» додано дзвіночок і попередження групи; раніше 3.02: «Я вже учасник»: `POST /join/account/groups` і `/join/account/enter` (idToken Google/Apple → лише власні групи → сесія), `/member` на клієнті; повідомлення «Сесія завершилась» на старті після відмови сервера; тексти старого інвайту й великого екрана кажуть, що робити; раніше 3.01: переходи між сторінками: кожна сторінка малюється на власному тлі (`OpaquePageTransitions` у `pageTransitionsTheme`) — стара сторінка не просвічує крізь нову; раніше 3.00: веб: сесія спільна між вкладками — `PreferencesSessionStore.read` перечитує сховище (`reload`), refresh під `SessionLock` (Web Locks API) з повторним читанням, відхилений refresh не стирає сесію, якщо інша вкладка вже записала нові токени; раніше стара вкладка надсилала використаний токен і сервер відкликав усю сесію; раніше 2.99: збірка 1.0.0+5: усі виправлення тестування 02.12 (перехід до фото без «шторки», нижній бар, статус-бар, теплий старт інвайту, `ITSAppUsesNonExemptEncryption`); раніше 2.98: нижній бар телефона: підписи 11 sp, без переносу всередині слова (масштаб тексту бару обмежено 1.15), `labelPadding` 0; статус-бар: `statusBarStyleFor(brightness)` в `appBarTheme` і `GlassBackground` — темні іконки на світлій темі, світлі на темній; assetlinks.json і Firebase мають сертифікат підпису Play (SHA-256 B7:34…, SHA-1 0F:E3…); раніше 2.97: `POST /auth/organizer` приймає лише токени `google.com` і `apple.com`; `password`, `emailLink` і анонімні → 403 `provider_not_allowed`; раніше 2.96: `ITSAppUsesNonExemptEncryption=NO` в iOS Info.plist (Export compliance); `docs/store/app-store-connect.md` — аркуш «скопіюй-встав» для App Store Connect і Play; раніше 2.95: переглядач фото: фото з’являється плавно над заглушкою (`viewer-photo-placeholder`), без «порожньої шторки»; раніше 2.94: маршрут `/j/:token` (`inviteLinkRoute`) у роутері: інвайт-посилання, що доходить до вже запущеного застосунку, веде на `/join?t=`, а не на «Page Not Found»; збірка 1.0.0+4; раніше 2.93: збірки сторів лише через `tool/build_release.sh`: `--dart-define=API=<прод>` і перевірка, що в AAB/IPA немає `localhost:3000`; 1.0.0+2 було зібрано без API (localhost) — замінено на 1.0.0+3; раніше 2.92: збірка 1.0.0+2 (AAB; IPA не зібрано: у keychain немає сертифіката Apple Distribution, Xcode без акаунта); раніше 2.91: рев'ю 87f13cc: вхід у Mini App за самим приватним чатом (Start) прибрано — лише `telegramUserId` з підписаного `initData`, бо одноразове посилання могли переслати; сердечко лайка на власному фото сіре, тап і підказка пояснюють «Вподобати можна лише фото інших» (`likeOwnPhoto`); один активний опитувач підключення Telegram; раніше 2.90: відгуки тестування: стрічка — фільтри чипами в `Wrap`, «Мої»/учасник взаємовиключні, для «Мої» чи учасника сітка квадратних мініатюр (`feed_grid.dart`); «Сьогодні» — `TodayCard` і `JokersCard` з `AutomaticKeepAlive` (без перебудови при гортанні); аркуш відправки не мигає кнопками після успіху; Telegram: бот-повідомлення — кнопка «Відкрити гру» з `t.me/<бот>/<mini app>?startapp=<токен запрошення>` замість URL сайту, кнопка «нагадування в Telegram» показує помилку, коли посилання не відкрилось (на вебі повтор у цій вкладці), картка опитує підключення до 2 хв; раніше 2.89: Android: з маніфесту прибрано AD_ID, ACCESS_ADSERVICES_AD_ID, ACCESS_ADSERVICES_ATTRIBUTION (`tools:node="remove"`) і вимкнено збір рекламного ID Analytics; раніше 2.88: екран запуску: iOS `LaunchScreen` — однотонний фон `LaunchBackground` (#F4F6FA світла / #0E121D темна) і марка «Скло» 64 pt по центру; Android: `launch_background` — той самий колір (`values/colors.xml`, `values-night`) і `launch_mark.png`, Android 12+ — `windowSplashScreenBackground`; збірки 1.0.0+1 перезібрано; раніше 2.87: перший реліз: версія застосунку 1.0.0+1 (`app/pubspec.yaml`, телеметрія `1.0.0`); збірки AAB (upload-ключ) і IPA (App Store, Apple Distribution) для сторів лежать поза репозиторієм у `commandvibe-releases/1.0.0+1/`; раніше 2.86: Санта: `GET /groups/:id/santa` віддає `drawnAt`, шапка після жеребкування — «Жеребкування проведено: <дата>» (без дати — «Жеребкування проведено»), а не запланована дата; команда «/connect КОД» у картці Telegram не переноситься; раніше 2.85: бренд-марка — затверджена іконка «Скло» (`assets/brand/glass_mark.png`) у шапці бічної панелі й у підвалі PDF-звіту замість іскор на темному квадраті; у `web/index.html` і `manifest.json` іконки з `?v=2`, щоб браузер перезавантажив favicon; раніше 2.84: вкладки групи (`groupTab`) прив'язані до id групи: пуш, що відкриває іншу групу, більше не лишає в уже відкритих вкладках дані попередньої групи (знайдено на Samsung); раніше 2.83: картка «Telegram-чат групи» в «Запросити»: три кроки (додати бота в групу → /connect КОД → бот відповість), кнопка «Відкрити @CommandVibe_bot» (`AppConfig.telegramBot`), «Копіювати команду» з уже підставленим кодом; раніше 2.82: бот: `/connect` у приваті відповідає підказкою «надішліть у чаті групи», у групі без коду чи з недійсним — підказка, де взяти код; код з великими літерами приймається; до 8 відповідей на `/connect` на хвилину на чат; раніше 2.81: сезонні пакети: «Новий рік і Різдво», «Зима», «День народження команди» (по 14 завдань UA/EN, `docs/review/2026-12-02-season-packs-2.md`); «Без пакета» — гра без пакета (лише базовий каталог); `newyear` більше не означає базовий каталог; раніше 2.80: бот: голий `/start`/`/help` у приватному чаті — привітання UA/EN з кнопкою Mini App (`t.me/<бот>/<TELEGRAM_MINI_APP, типово play>`) і підказкою `/connect КОД`; раніше мовчав; раніше 2.79: час коментаря біля імені: «щойно», «N хв», «14:32» сьогодні, «вчора 14:32», «1 груд.» раніше (з роком для іншого року), мова застосунку, пояс пристрою — `commentTimeLabel`; поряд лишається «змінено»; раніше 2.78: стабільне посилання-запрошення: токен = HMAC(`INVITE_LINK_KEY` із Secret Manager `invite-link-key:1`, groupId + `inviteEpoch`), «Запросити» показує поточне посилання й QR без скидання (`GET /groups/:id/invite`), «Створити нове посилання» (з підтвердженням) збільшує лічильник і записує, хто й коли (`inviteResets`, лише власнику, + рядок у журналі `invite.reset`); токен перевіряється порівнянням з обчисленим (constant-time); групи зі старими випадковими токенами — один раз скинути; ключ не міняти — зламає всі надруковані QR; раніше 2.77: назва застосунку «CommandVibe» в лаунчері Android, iOS і манифесті вебу; `assetlinks.json` має відбитки і поточного ключа, і upload-ключа (ключ Play App Signing — після першого завантаження в Play); раніше 2.76: коментарі: меню ⋮ з «Редагувати» (лише автор) і «Видалити», позначка «змінено»; API `PATCH …/comments/:commentId` (403 `not_yours` для не автора, організатор не редагує), подія `comment.edited` без тексту, `CommentItem.canEdit/editedAt`; раніше 2.75: підсвітка зони перетягування гасне надійно: лічильник enter/leave, тиша 1200 мс, `dragend`, `blur`, `drop` — не лише `dragleave`; раніше 2.74: API: `GET /join/:token` додає `groupId`, лише коли запит має дійсну сесію організатора-власника групи — «До групи» зі сканування QR веде в потрібну групу при кількох групах; сід тестів приймає `organizerUid`; раніше 2.73: власне посилання запрошення на пристрої організатора: «До групи» веде в групу сесії або в «Мої групи», не на «Нова група»; раніше 2.72: перетягування фото на вебі: `core/platform/photo_drop*.dart`, зона в аркуші відправки, ті самі перевірки, що й вибір файлу, вимкнено при «лише з камери»; аркуш закривається один раз після відправки; раніше 2.71: деплой вебу через `tool/deploy_web.sh`, захист від збірки на localhost; раніше 2.70: HR-звіт у PDF: кнопка поряд із CSV, генерація на клієнті пакетом `pdf`, шрифт Roboto у `assets/fonts`; раніше 2.69: QR-код запрошення: картка під посиланням, PNG для друку, на весь екран; пакет `qr_flutter`; раніше 2.68: іконка «Скло» у застосунках і вебі: `flutter_launcher_icons`, `app/flutter_launcher_icons.yaml`, джерела в `app/assets/icon/`; раніше 2.67: глибокі посилання на вкладки, контраст темної теми, спільна модель групи, перегортання фото мишею; раніше 2.66: CI застосунку, golden ключових екранів, прибрано 11 невикористаних ключів; раніше 2.65: крок 10: фінальний прохід — TV топ-5, доступність, 200% тексту; раніше 2.64: крок 9: Санта/фінал/вхід/список груп у системі, видалення групи в панелі; раніше 2.63: крок 8: панель організатора; раніше 2.62: крок 7: профіль картками; раніше 2.61: крок 6: рейтинг із вкладками, перемикач теми, банер згоди праворуч від рейла, інспектор дня за замовчуванням; раніше 2.60: редизайн, крок 5: календар-картки з легендою і прогресом, інспектор дня, панель переглядача зі стрілками; редизайн, крок 4: стрічка 1–4 колонки, чіпи-фільтри, клавіатура переглядача, банер згоди під сторінкою; редизайн, крок 3: «Сьогодні» 65/35 — рейтинг команди, міні-календар, призи, сітка «Вже виконали»; редизайн, крок 2: оболонка — рейл 72/240, верхня панель, брейкпоінти 768/1280; редизайн, крок 1: дизайн-система — токени за spec і компоненти `core/design`, `docs/design-system.md`; сторожа версії вебу: банер «Вийшла нова версія гри» для вкладки, відкритої до деплою; ks_core v0.10.1 і ks_push-v0.1.3: підказка-бульбашка ≤ 480 px; вади вебу на широкому екрані: кнопки згоди й «Далі» підказок, текст у «Сповіщеннях», висота фото в стрічці, фото й коментарі поруч; роль організатора в екрані Санти — із сесії; хвилі 2–3 на живому вебі 30.11; сезонні пакети погоджено; ks_core v0.10.0 і ks_push-v0.1.2: App Check і помилки у вебі; ключ підпису Android у `app/android` під `.gitignore`; Санта не скасовується з дня обміну; рішення власника за рев'ю: Auth-запис Google/Apple учасника видаляється, коли ним ніхто не користується; Тайний Санта скасовується без імен, коли після жеребкування лишається менше 3; ключ сайту reCAPTCHA Enterprise для вебу в `AppConfig.recaptchaSiteKey`; консолі: увімкнено App Check API і Crashlytics API, App Attest для iOS зареєстровано — з боку консолей iOS App Check готовий; статус стеку хвиль 2–3 і `docs/stack-status.md`; індекс `accountIndex/{uid}`: один акаунт Google/Apple — один учасник групи навіть при одночасних прив'язках; наскрізне рев'ю стеку: атомарні зміни Санти й вибору на зборах, запечатані посилання на фото, «кімната» для екрана, захист малих відділів у HR-звіті, стирання відео, підсумки перед стиранням, один повтор гри; «Нова гра з цією командою»: повтор гри з фіналу, учасники входять одним дотиком; довідка «Як грати» / «Як вести гру», порожні стани з дією, помилки завантаження з повтором; preview wave2 оновлено всім стеком до firebase-admin 14, демо однією командою `tool/demo_preview.sh`; спостережуваність: JSON-логи з requestId і trace, log-based метрики, конфіги сигналів, web app_exception; аудит безпеки: ліміти частоти, матриця чужого доступу, анонімність підказок Санти, призи не в загальному виді групи; фінальне відео 30–60 с, «не показувати у фіналі»; «лише з камери»: налаштування групи, позначка фото не за правилом; розширений HR-звіт: динаміка, відділи від 5 осіб, порівняння з попередньою грою; сезонні пакети весна/літо/тімбілдинг; прив'язка Google/Apple учасника для входу без PIN; перегляди фото для автора; режими гри: естафета, шанс відігратися, голосування, раптова клітинка, парне завдання; джокери за серії; підготовка до запуску: воронка GA4, онбординг організатора, доступність при 200% тексту, кешування вебу й заставка, тік на 200 груп за ~2 с, темп Telegram, стабільні e2e; хвиля 2: власне фото як аватар, персональні посилання, тема Telegram у Mini App, ZIP моїх даних; англійська — мова застосунку на вибір, мова групи для пушів, бота й сторінки запрошення; фінал — топ-3, номінації, призи, колаж; HR-звіт із CSV; особисті нагадування в Telegram, фільтр «Найпопулярніші», подія «вийшла на 1-ше місце»; режим зборів — рулетка учасників наживо, великий екран лише для читання; призи з перемикачем «показувати одразу», анонімне «Штурхнути»; Тайний Санта; тік тепер справді запускає автостирання; адаптивний макет: класи ширини 600/1024, рейка від 600, підписана рейка й дві панелі від 1024, стрічка в 2–3 колонки, діалоги замість нижніх аркушів; перевірка полів у всіх формах: спільні правила `core/forms/field_rules.dart`, помилки під полем; сервер на сміттєві тіла відповідає 4xx із кодом; підтвердження перед кожною руйнівною дією: спільний `confirmDestructive`, для групи — ввести назву, для акаунта й моїх даних — «ВИДАЛИТИ»; решта Minor рев'ю: банери видалення й автостирання для всіх на кожній вкладці, вихід із видаленої групи, автостирання чернеток і перевірка за `retentionCheckAt`, від'єднання втраченого Telegram-чату, `initData` прибирається з адреси, Mini App з меню бота просить посилання або код, окремий текст `telegram_taken`; вхід організатора через Apple; Android release лише upload-ключем із ~/keystores/commandvibe/key.properties; ks_core v0.10.1 і ks_push-v0.1.3 на тегах; App Check у клієнті Android/iOS; виправлення за фінальним рев'ю: стирання лише після обох попереджень, нічні повідомлення бота о 08:00, згода обов'язкова, Telegram — індекс унікальності й відв'язка, сесії стираються, VAPID для веб-пушу; видалення групи з 24 год, видалення акаунта, автовидалення через 30 днів із попередженнями, посилання політик за мовою; P6b: Telegram Mini App — вхід без PIN, бот у чаті групи, код прив'язки в застосунку; P7: згода, аналітика за згодою, «Видалити мої дані»)

> **Статус (2026-11-29):** у `main` — хвиля 1. Хвилі 2–3 — лінійний стек із 98 комітів до `fix/link-race`, з усіма перевірками зеленими (крім контракту Firestore на емуляторі). Сервер усього стеку на живому (`commandvibe-api-00073-tid`), веб стеку — лише на preview `wave2`. Злиття й веб на живий сайт чекають «ок» власника. Гілки, що на живому і що від кого чекаємо — `docs/stack-status.md`.

## Загальна інформація

- Групова фото-челендж гра: організатор запускає гру на 7–31 день, щодня відкривається завдання, учасники виконують його фото. Чужі фото розмиті, доки учасник не виконав завдання сам або не минуло 2 дні (о 9:00 за часом групи).
- Бали, лайки як голоси, рейтинг наживо, рулетка, фінал (топ-3, номінації, колаж), HR-звіти. Хвилі 2–3 (в `main` і на живому з 30.11): Тайний Санта, призи, режими гри й джокери, збори з великим екраном, фінальне відео, сезонні пакети, прив'язка акаунта, «Нова гра з цією командою», довідка.
- Назва CommandVibe. Веб: `commandvibe.karavanstudio.dev` (Firebase Hosting, сайт `commandvibe-ks`). Firebase-проєкт `commandvibe-ks`, усе в `europe-central2`.
- Платформи з першого дня: Web (PWA), Android, iOS (стори — окреме рішення власника).
- Старт перших груп — коли готова вся хвиля 1 (орієнтир 10–12 грудня).
- Мови: UA і EN. Анти-цілі: стеження за людьми, витік фото, ручна щоденна робота організатора.

## Модулі

- **`server/`** — NestJS + TypeScript (Cloud Run `commandvibe-api`):
  - `data/` — моделі й репозиторії за інтерфейсами (`memory/` для тестів і локально, `firestore/` для роботи), контрактні тести спільні.
  - `auth/` — власні сесії (`SessionService`), `AuthGuard` (глобальний; `@Public()` — виняток), `/auth/refresh|logout|me`.
  - `organizers/` — вхід організатора: Firebase ID token → сесія сервісу.
  - `groups/` — створення групи, посилання-запрошення (ротація, закриття), доступ власника/учасника.
  - `members/` — приєднання за посиланням, підтвердження нових, PIN, дії організатора, сторінка запрошення `/j/:token`.
  - `game/` — гра: `game-time.ts` (час у поясі групи з урахуванням DST), `task-picker.ts` (авто-підбір без повторів з урахуванням категорій і сезону, «Інше»), `roulette.ts` (кому крутити — хто крутив найменше; колесо з номерів днів), `calendar.service.ts` (налаштування гри, конструктор календаря), `game-engine.ts` (`advance` — ідемпотентне відкриття днів і рулетка; `spin`; `today`), `tick.controller.ts` + `tick.guard.ts` (`POST /internal/tick` для Cloud Scheduler з власною перевіркою OIDC), `game-events.ts` (події в тему `group:<id>`).
  - `photos/` — фото дня: `image-type.ts` (тип за магічними байтами), `image-pipeline.ts` (sharp: поворот за EXIF, 1600 px, JPEG без метаданих, розмите прев'ю з 32 px), `exif-time.ts` (час зйомки), `photo-access.ts` (`decidePhotoAccess` — єдине джерело правди про доступ), `photo-url.ts` (підписані посилання `/p/<token>`, ключ з HKDF від `SESSION_SIGNING_KEY`), `photo-store.ts` + `gcs-photo-store.ts` (пам'ять і GCS), `upload-gate.ts` (ліміти одночасних завантажень і обробок), `read-body.ts` (читання тіла з ліміту 20 МіБ), `photos.service.ts`, `moderation.service.ts` (скарги, приховування), контролери.
  - `progress/` — `GET /groups/:id/progress`: по днях скільки виконали й чи виконав глядач, `currentDay`. `feed/` — `GET /groups/:id/feed`: стрічка фото всіх днів новіші згори, курсор, фільтри, доступ — той самий `decidePhotoAccess` через `PhotosService.feed`. `standings/` — `GET /groups/:id/standings`: бали (у P4 лише 10 за кожне видиме фото), спільні місця, «моє місце» з відставанням. Вибір аватара — `PUT /groups/:id/me/avatar` (`members/avatars.ts`, 24 id).
  - `points/` — `points-engine.ts` (чиста `computePoints`: таблиця балів розділу 9 — виконання 10, швидкість +5/+3/+2, пізнє −2 за добу не нижче 4, симпатії `floor(5×лайки/(гравців−1))` до 5, спільна ціль 80% +3), `points.service.ts` (знімок: бали, прихильники; журнал глядача), `GET /groups/:id/points`. `likes/` — `PUT|DELETE …/days/:day/submissions/:memberId/like`. `comments/` — `GET|POST …/comments`, `DELETE …/comments/:id` (≤ 500 символів). Доступ до лайків і коментарів — той самий `decidePhotoAccess` через `PhotosService.accessFor`. `PATCH /groups/:id/settings {likesCountOnly}` — організатор.
  - `realtime/` — підключення ks_server realtime: доступ до тем `group:<id>` і `org:<id>`, події учасників.
  - `content/` — каталог завдань дня v2 (164 завдання UA + EN, погоджено власником 28.11; дані — `task-catalog.data.ts`, модель — `task-catalog.model.ts`). Категорії: `home` вдома, `street` вулиця, `office`, `cheap` дешево, `kids` з дітьми, `winter`, `summer`, `team` командне, `pair` парне — 1–4 на завдання, ≥30 у кожній (тест). Аудиторії v1 (офіс/студенти/друзі/сім’я) лишилися полем «для кого»; теми v1 «креатив» і «вихідні» прибрано. `isOfferedInMonth`: літо — травень–вересень, зима — листопад–березень. Таблиця для правки власником — `docs/content/task-catalog-v2.md` (генерує `src/content/render-catalog.ts`; тест звіряє її з даними; v1 — історична). У Firestore — лише після «каталог погоджено».
  - `shared/realtime`, `shared/app_check` — копії бібліотек (sync із чистих клонів тегів ks_server v0.3.0, ks_core v0.6.2), не редагуються.
  - `testing/` — `/test/seed-group`, лише з `NODE_ENV=test` і пам'яттю.
- **`app/`** — Flutter (Web/Android/iOS), feature-first, MVVM на ChangeNotifier, go_router:
  - `core/platform/` — абстракції з реалізаціями для вебу й застосунків: `SessionStore` (localStorage / secure storage), `InviteLinkSource` (`/join?t=` / App Links і Universal Links `/j/`: пакет і bundle ID `com.karavanstudio.commandvibe`, `app/web/.well-known/assetlinks.json` і `apple-app-site-association` з Team ID `8RTTR2Y32B`; тест `app_links_config_test.dart` звіряє їх із нативними проєктами), `PhotoSource` (image_picker без зменшення — EXIF зберігається), `OrganizerSignIn` (popup→redirect / signInWithProvider).
  - `core/api/` — `ApiClient` (токен, `x-realtime-session`, один спільний refresh на `401`).
  - `core/theme/` — «Скло»: `GlassTokens` (макети E/E2), `GlassPanel` з запасним варіантом без розмиття.
  - `features/` — `welcome`, `organizer_auth`, `groups` (створення, поширення запрошення, головна групи з живим списком), `calendar` (налаштування гри, редактор календаря: «Інше», з каталогу, своє завдання, переставити дні), `photos` (дані й надсилання, «Виконати», смуга фото дня, розмиті плитки, перегляд на весь екран, скарги й приховування), `today` (картка «Сьогодні»: завдання дня або рулетка з синхронною анімацією), `join` (приєднання, очікування підтвердження, PIN, повернення; організатор, що відкрив своє посилання, не перезаписує сесію).
  - Вкладки групи (`features/shell`, `core/ui/adaptive_shell.dart`): нижня панель до 840 px, бічна від; маршрути `/g/:id/feed|days|rating|me`, п'ята — «Я» (учасник) або «Група» (організатор: інструменти, запрошення, скарги). `AccessWatcher` у оболонці виводить з групи, коли доступ відкликано. `core/realtime/live_loader.dart` — значення з API, що оновлюється подіями групи.
  - Шапка й «Стрічка» (v3.11): `glassAppBar`/`pageAppBar` (`core/ui/page_heading.dart`) — заголовок ліворуч, розмиття під ним без лінії, вміст прокручується під шапкою (`TabPage`, `FeedView`, `PhotoViewerView`). Фільтри — `FeedFilterMenu` (⋮, один за раз) і `ActiveFilterChip`; «Мої» та учасник показуються сіткою; картка `FeedCard` — фото 4:3 (`feedPhotoRatio`).
  - `features/progress`, `standings`, `feed`, `avatars`, `profile` — клієнтські частини P4; `features/calendar/ui/days_view.dart` — сітка дверцят і шторка дня.
  - `l10n/` — UA (основна) і EN.
- **`tool/`** — `deploy_api.sh` (ревізія `candidate`), `deploy_web_preview.sh`, `demo_preview.sh` (дві демо-групи на живому API для preview `wave2`; потрібен `gcloud auth application-default login`; друкує посилання входу на preview), `e2e_web.mjs` (сценарій у headless Chrome). Порядок деплою — `docs/deploy.md`.
- **Спільні бібліотеки (змінювати звідси заборонено):** ks_core (клієнт; веб-прогалини — задача ks_core/2026-11-26-web-support), ks_server (сервер).

## Архітектура

- Клієнт працює лише з сервісом: REST + WebSocket. Firebase на клієнті — лише Auth (і App Check); Firestore/Storage — правила «заборонено все».
- **App Check (v2.18):** кожен запит до API з Android і iOS іде через `AppIntegrityClient` з ks_core (`core/api/api_http_client.dart`): заголовок `X-Firebase-AppCheck`, якщо токен готовий за 2 с; старт і запити ніколи не чекають і не блокуються. Провайдери: Play Integrity; App Attest із запасним DeviceCheck (entitlement `appattest-environment = production`); debug-збірки — debug-провайдер (токени реєструє власник у Firebase). Веб (v2.51, ks_core v0.10.0): `appCheckTokenSource()` — reCAPTCHA Enterprise з `AppConfig.recaptchaSiteKey`; кожен запит несе `X-App-Platform` (`web`/`android`/`ios`); реєстрація push-токена йде тим самим клієнтом (`AppPush.platform(httpClient:)`), тож і вона з App Check. Консолі (2026-11-30): App Check API увімкнено; для iOS зареєстровано лише App Attest (TTL 3600 с), DeviceCheck — ні (мін. iOS 15). Перевірка `verified` — на пристроях у кінці хвилі. Сервер — `APP_CHECK_MODE=monitor`; `enforce` вирішує власник після тижня метрик (≥95% `valid` на платформі).
- Сесії: токен доступу HS256 (15 хв, ключ `SESSION_SIGNING_KEY` із Secret Manager) + токен оновлення `<sessionId>.<секрет>` (у базі SHA-256, ротація при кожному оновленні; повтор старого → відкликання всієї сесії). Відкликання діє одразу (перевірка сесії на кожному запиті).
- PIN: спроба резервується атомарно до перевірки argon2 (`reservePinAttempt`), тож паралельні запити не обходять блок 5 спроб / 15 хв.
- Ротація refresh — атомарне «порівняти й замінити» (`rotateRefresh`); програш гонки = повторне використання → відкликання.
- `401` від `AuthGuard` має `code: token_invalid`; клієнт оновлює сесію лише на нього, а перед оновленням перечитує сховище (токени могла вже оновити інша вкладка чи запит).
- Клієнт: `ObservedSessionStore` — сигнал для go_router; втрата сесії одразу виводить із захищених сторінок.
- Id групи й учасника в URL — лише `^[a-f0-9]{20}$` (`400 invalid_id`); id документа-індексу імені — SHA-256 від ключа імені.
- Guard-и: `AuthGuard` → `AppCheckGuard` (режим `APP_CHECK_MODE`, за замовчуванням `monitor`).
- Realtime: `verifyToken` = перевірка сесії; `group:<id>` — активні учасники й власник; `org:<id>` — лише власник. Вилучення учасника: статус `removed` → відкликання сесій → `disconnectUser` (закриття `4403`). `member:<id>` — особиста тема учасника (навіть у статусі `pending`): `member.approved` після підтвердження.
- Один екземпляр сервісу (`min/max-instances=1`), `--timeout=3600 --concurrency=1000`.
- Firestore: база з назвою `commandvibe` (europe-central2), не `(default)`; сервер бере назву з `FIRESTORE_DATABASE` (за замовчуванням `(default)`, як в емуляторі).
- Вхід через Apple (v2.20): кнопка «Увійти через Apple» поруч із Google на `/org/login`; ks_core `AppleOptions()` (scopes email, name). iOS — рідний вхід (entitlement `com.apple.developer.applesignin = Default`), Android і веб — через Services ID `com.karavanstudio.commandvibe.web` (return URL `https://<домен>/__/auth/handler` для commandvibe.karavanstudio.dev, commandvibe-ks.web.app, commandvibe-ks.firebaseapp.com).
- Вхід Google у вебі йде через домен сторінки (`authDomain` = домен Hosting): блокування сторонніх cookie ламало redirect (перевірка першого дня).
- Фото: клієнт надсилає оригінал (≤ 15 МіБ, HEIC відхиляється з поясненням); сервер приймає ≤ 20 МіБ, визначає тип за магічними байтами, повертає за EXIF, зменшує до 1600 px, видаляє всі метадані, робить розмите прев'ю (з 32 px, тож відновити фото неможливо). Сирий оригінал не зберігається ніде. Файли — у бакеті `commandvibe-ks-photos` (`groups/{g}/cells/{dd}/{member}/{version}/photo.jpg|blur.jpg`); клієнти бачать лише короткі підписані посилання `/p/<token>` самого API (5–10 хв), і доступ перевіряється наново при кожній віддачі файлу.
- Доступ до фото: чужі фото розмиті, доки учасник не виконав завдання сам або не настало розкриття (`revealAt` = 9:00 другого дня після запланованого дня, за поясом групи); організатор, що не грає, бачить розмите до розкриття, а повне — лише фото з відкритою скаргою; приховування саме по собі не знімає розмиття. Позначку «знято раніше» і підказку камера/галерея бачить лише організатор.
- Розкриття — крок `GameEngine.advance` (подія `photos.revealed`, один раз завдяки `markRevealed`); гра завершується, коли розкрито фото останнього дня (раніше — через 24 год після відкриття).
- Навантаження: до 8 тіл одночасно, до 2 обробок sharp із чергою 6, понад ліміт — `503 busy` + `Retry-After: 3`; Cloud Run `--memory=1Gi --cpu=1`.
- Гра: день відкривається о `openTime` у поясі групи (DST враховано). `GameEngine.advance` викликають і `/internal/tick` (щохвилини), і читання `calendar`/`today`, тож гра йде й без Scheduler. Рулетка: гра обирає учасника, що крутив найменше; на це 3 год від початку вибору, далі крутить гра; колесо — номери закритих днів (не назви), завдання за обраними дверцятами міняється місцями з сьогоднішнім; пропущені дні відкриває гра. Анімація однакова в усіх: клієнти рахують її від часу сервера.
- Деплой бекенду: ревізія `candidate` без трафіку → перевірки → трафік (з дозволу).

## Сповіщення (P6a)

- **Сервер:** модуль `shared/push` (копія з ks_server v0.4.0, `npm run sync:push`, перевірка в `check.sh`) дає токени й відправку; `notifications/`: список по учасниках (`groups/{g}/notifications`, ключ `${memberId}_${key}` робить подію ідемпотентною, до 200 на людину), `NotificationSources` (події гри → записи), `PushNotifier` (рішення про пуш), `RemindersService` (виклик у `/internal/tick`).
- **Хто що отримує:** день відкрито → усі активні гравці (пізніше приєднаним старе не віддаємо); розкриття фото — лише в застосунку; «твоя черга» → обраному; коментар → автору фото (не собі); лайки → один запис на фото, лічильник росте, знову непрочитаний, без пуша; новий учасник на підтвердженні й скарга → лише власнику (ключ `org:<uid>`); вечірнє нагадування о 19:00–22:00 за часом групи лише тим, хто не виконав день, раз на день.
- **Правила пуша:** лише види з таблиці (день, черга, нагадування, коментар, новий учасник, скарга); категорії «завдання» і «лайки й коментарі» вмикає учасник, службові — ні; тихі години 22:00–08:00 — пуш пропускається, запис у застосунку лишається; не більше 3 неособистих пушів на людину за місцеву добу (черга, скарга, новий учасник — поза лімітом); у тексті й `data` лише `route` і `kind`, жодних імен чи текстів; помилка відправки не ламає дію.
- **Токени:** акаунт пуша — `o:<uid>` для сесії організатора (також коли він грає), `m:<memberId>` для решти.
- **Застосунок:** `core/push/push_gateway.dart` — єдине місце, що називає бібліотеку пушів (перехід на ks_push — зміна залежності й цього файла); `AppPush` (сервіс + реєстрація токена через `SessionHttpClient`, видалення токена перед вибраним виходом), `PushNavigation` (лише `/g/<id>/<сторінка>`, для учасника — лише його група), дзвіночок у `TabPage` (`GroupBell`), екран `/g/:id/notifications`, спливні повідомлення й крапки на вкладках (`GroupEffects`), картка налаштувань на вкладці «Я/Група». У передньому плані системні пуші не показуємо.
- **Платформа:** iOS — `aps-environment` у `Runner.entitlements`, `UIBackgroundModes: remote-notification`, `registerForRemoteNotifications` в `AppDelegate`; Android — `POST_NOTIFICATIONS`, core library desugaring; веб — `web/firebase-messaging-sw.js` і публічний VAPID-ключ `commandvibe-ks`, вбудований у `AppConfig` (порожній `--dart-define=VAPID_KEY=` вимикає веб-пуш). Тест на файли: `test/core/platform/push_platform_config_test.dart`.
- Не в P6a: Telegram-бот і Mini App (P6b, потрібен токен бота від власника), «тебе обігнали», спільна ціль, джокер, штурхнути, підсумки.

## API

Усі маршрути, крім `@Public()`, вимагають `Authorization: Bearer <access>`; помилки — JSON із `code`.

| Метод | Шлях | Хто | Що |
|---|---|---|---|
| GET | `/health` | публічно | `{ok:true}` |
| POST | `/auth/organizer` | публічно | `{idToken}` (Firebase, Google/Apple/email; приватна адреса Apple приймається) → `{accessToken, refreshToken, expiresAt, organizer}`; інший провайдер → `403` |
| POST | `/auth/refresh` | публічно | `{refreshToken}` → нова пара; повтор старого → `401` і відкликання |
| POST | `/auth/logout` | сесія | `204` |
| GET | `/auth/me` | сесія | суб'єкт сесії |
| POST | `/groups` | організатор | `{name, timezone, playsToo=true, approveNew=false}` → `{group, inviteUrl}` |
| GET | `/groups` | організатор | `{items:[{id,name,status,activeMembers,createdAt}]}` — лише власні, нові спершу |
| PUT / DELETE | `/groups/:id/days/:day/submissions/:memberId/like` | гравець | `204`, ідемпотентно; лише фото, видиме повністю; своє — `403 own_photo`; розмите/приховане — `403 not_visible`; не грає — `403 not_playing`; подія `like.changed` `{dayIndex, memberId}` |
| GET / POST | `/groups/:id/days/:day/submissions/:memberId/comments` | гравець/організатор (читання), гравець (запис) | `{items:[{id, memberId, displayName, avatar?, text, createdAt, mine, canDelete}]}`; `POST {text}` → `201`; порожній або > 500 символів → `400 invalid_text`; події `comment.created` |
| DELETE | `/groups/:id/days/:day/submissions/:memberId/comments/:commentId` | автор коментаря або власник | `204`; чужий → `403 not_yours`; подія `comment.deleted` |
| GET | `/groups/:id/notifications` | власник / учасник | `{items:[{id, kind, dayIndex?, actorName?, actorAvatar?, count?, createdAt, read}], unread}` — лише власні записи (гравець: за `memberId`; власник: ще службові `org:<uid>`); вилучений актор — без імені |
| POST | `/groups/:id/notifications/read` | власник / учасник | `{ids?}` → `204`; без `ids` — усі свої; подія `notification.read` |
| GET / PUT | `/groups/:id/me/notification-settings` | гравець | `{tasks, social, playing}` · `PUT {tasks?, social?}` → `204`; порожнє або не boolean → `400 invalid_settings`; організатор, що не грає → `403 not_playing` |
| PUT / DELETE | `/me/push-token` | сесія | `{token, platform: android, ios або web}` / `{token}` → `204`; акаунт береться із сесії (`o:<uid>` / `m:<memberId>`), токен переходить до акаунта, що зареєстрував його останнім |
| DELETE | `/groups/:id/me` | учасник | «Видалити мої дані» → `204`: фото, коментарі, лайки, сповіщення, токени пуша стираються, запис знеособлюється («Учасник видалений», статус `removed`), сесії відкликані, ім'я вільне; організатор → `403 member_only` |
| GET | `/groups/:id/points` | гравець | `{total, entries:[{dayIndex, kind: done|speed|late|sympathy|goal, amount, detail?}]}` — лише власні записи; організатор не грає → `403 not_playing` |
| PATCH | `/groups/:id/settings` | власник | `{likesCountOnly: boolean}` → `204`; інше → `400 invalid_settings` |
| GET | `/groups/:id/progress` | власник / учасник | `{days:[{dayIndex, done, total, mine}], currentDay?, serverTime}`; приховані фото й неактивні не рахуються; `mine: null` — організатор не грає |
| GET | `/groups/:id/feed?day&memberId&mine&limit&before` | власник / учасник | `{items:[фото дня + dayIndex, taskTitle, revealAt, avatar], next?}`; розмите без `photoUrl`; приховані й вилучених немає; погане `before` → `400 invalid_cursor` |
| GET | `/groups/:id/standings` | власник / учасник | `{items:[{memberId, displayName, avatar?, points, rank, mine, fans}], me?:{rank, points, toNext?}}` |
| PUT | `/groups/:id/me/avatar` | учасник / організатор-гравець | `{avatar: 'av01'..'av24' \| null}` → `204`; невідомий id → `400 invalid_avatar`; організатор не грає → `403 not_playing` |
| GET | `/groups/:id` | власник / активний учасник | група (без хешу запрошення) |
| POST | `/groups/:id/invite/rotate` · `/invite/close` | власник | нове посилання · закрити |
| GET | `/groups/:id/members` | власник (з `pending`) / учасник | список |
| POST | `/groups/:id/members/:mid/approve` · `/remove` · `/reset-pin` | власник | `204` |
| PATCH | `/groups/:id/members/:mid/name` | власник | `409 name_taken` |
| GET | `/join/:token` | публічно | `{groupName, memberCount, approveNew}`; закрите → `410` |
| POST | `/join` | публічно | `{token, displayName, department?, consent:{version}, telegram?:{initData}}` → сесія учасника (згода обов'язкова, зберігається в `member.consent`; непридатний `initData` лише не прив'язує Telegram); `409 name_taken / telegram_taken`, `410 invite_closed`, `422 consent_required / group_full / invalid_name / invalid_department` |
| POST | `/join/returning` | публічно | `{token, displayName, pin}` → сесія; `401 wrong_pin {attemptsLeft}`, `429 pin_locked {retryAfterSeconds}`, `401 no_such_login` |
| GET | `/me` · PUT `/me/pin` | учасник | профіль · PIN рівно 4 цифри |
| GET | `/j/:token` | публічно | HTML з OG-тегами → `/join?t=`; закрите → `410` |
| GET | `/catalog?category=&q=` | організатор | завдання каталогу для вибору |
| PUT | `/groups/:id/game` | власник | `{startDate, days 7–31, openTime?, mode auto\|roulette, categories}` → календар; `422 invalid_date/start_in_past/invalid_days/invalid_time/invalid_mode/invalid_categories`, `409 game_started` |
| GET | `/groups/:id/calendar` | власник / учасник | `{game, days[], serverTime}`; учасник бачить `task` лише відкритих днів |
| POST | `/groups/:id/calendar/days/:day/other` | власник | інше завдання з тих самих категорій; `409 day_opened/no_more_tasks` |
| PUT | `/groups/:id/calendar/days/:day/task` | власник | `{taskId}` або `{custom:{title,description}}`; `422 unknown_task/invalid_custom`, `409 task_in_game/day_opened` |
| POST | `/groups/:id/calendar/days/:day/move` | власник | `{to}` — обмін завдань двох днів |
| GET | `/groups/:id/today` | власник / учасник | `{status, game?, day?, serverTime}`; у відкритого дня — `revealAt`; у `day` — `pickerMemberId`, `pickDeadlineAt`, `isMyTurn`, `spin`; завдання рулетки з'являється після кінця анімації |
| POST | `/groups/:id/roulette/spin` | вибраний учасник | `204`; `403 not_your_turn`, `409 not_picking/deadline_passed` |
| POST | `/internal/tick` | Cloud Scheduler (OIDC) | відкриває дні й крутить рулетку в усіх групах з грою (збій однієї групи не зупиняє решту; відповідь `{advanced, failed}`); `404`, доки не задано `TICK_AUDIENCE` і `TICK_INVOKER` |
| POST | `/groups/:id/days/:day/submission?source=camera\|gallery` | учасник (і організатор, що грає) | тіло — сирі байти `image/*`; `201 SubmissionView`; `413 photo_too_large`, `415 heic_unsupported/unsupported_type`, `422 invalid_image`, `403 not_playing`, `409 day_not_open/game_finished/already_submitted {version}`, `503 busy` |
| PUT | `/groups/:id/days/:day/submission?replaces=<version>` | автор | заміна до розкриття; `409 version_mismatch/reveal_passed/photo_hidden` |
| GET | `/groups/:id/days/:day/submissions` | власник / учасник | `{revealAt, revealed, canSubmit, mine?, items[], total, serverTime}`; у елемента `access` full\|blur, `photoUrl` лише при full, `moderation` лише власнику |
| GET | `/p/:token` | підписане посилання | JPEG або голий `404` (протерміновано, підроблено, доступ скасовано) |
| POST | `/groups/:id/days/:day/submissions/:mid/complaints` | учасник | `{reason?}` → `204`; `403 not_visible/not_playing`, `422 own_photo/invalid_reason`, `404 no_submission` |
| GET | `/groups/:id/complaints` | власник | відкриті скарги зі скаржниками |
| PUT | `/groups/:id/days/:day/submissions/:mid/hidden` | власник | `{hidden}` → `204`; приховування закриває скарги |
| POST | `/groups/:id/days/:day/submissions/:mid/complaints/dismiss` | власник | `204` |
| WS | `/ws` | сесія | протокол ks_server v1; теми `group:`, `org:`, `member:`; події фото `submission.created|replaced|hidden|restored`, `photos.revealed` (у `group:`) і `complaint.created` (у `org:`), без посилань і вмісту; події гри `day.opened`, `roulette.waiting`, `roulette.spin`, `game.finished` (у `group:`; без вмісту завдань); події `member.joined`, `member.removed`, `member.pending` (`org:`), `member.approved` (`member:`); `notification.created|read` `{recipients:[ключ]}` (у `group:`, службові — у `org:`); `comment.created` несе ще `by` (хто написав) |
| POST | `/test/seed-group` | лише `NODE_ENV=test` | тестова група; `{game:{mode}}` — гра, що почалась сьогодні |

## Моделі даних

Firestore (за репозиторіями): `organizers/{uid}` {email, displayName?}; `sessions/{id}` {subject{kind,id,groupId?}, refreshTokenHash, deviceInfo, createdAt, revokedAt?}; `groups/{id}` {ownerUid, name, timezone, status, settings{approveNew, memberLimit=50, likesCountOnly, departments[]}, inviteTokenHash, inviteClosed}; `groups/{id}/members/{mid}` {displayName, nameKey, status pending|active|removed, isOrganizer, organizerUid?, department?}; `…/members/{mid}/private/secrets` {pinHash?, pinFailures, lockedUntil?}; `groups/{id}/nameIndex/{nameKey}` {memberId} — унікальність імені в транзакції.
`groups/{id}.game` {startDate, days, openTime, mode auto|roulette, categories[]}; `groups/{id}/cells/{dayIndex 2 цифри}` {task (catalog taskId або custom title/description), opensAt, state closed|picking|open, openedAt?, pickerMemberId?, pickDeadlineAt?, spin? {startAt, durationMs, doors[], winnerIndex, by}} — усі переходи через `transition` (порівняти й замінити); відкриття рулеткою — `openBySpin` (одна транзакція: день відкривається, завдання з обраних дверцят і сьогоднішнє міняються місцями); статус групи міняє `setStatus` (теж порівняти й замінити).
`groups/{g}/cells/{dd}.revealedAt` — лише прибирає дубль події. `groups/{g}/cells/{dd}/submissions/{memberId}` {version, photoPath, blurPath, width, height, submittedAt (перше надсилання), updatedAt, takenAt?, source camera|gallery|unknown, flags{takenBefore}, status visible|hidden, hiddenAt?}; `groups/{g}/complaints/{dd_author_complainer}` {dayIndex, authorMemberId, complainerMemberId, reason, status open|resolved, createdAt, resolvedAt?}. Нових складених індексів немає.
`groups/{g}/notifications/{memberId_key}` {memberId (адресат; `org:<uid>` — службові), kind, dayIndex?, actorMemberId?, count?, createdAt, readAt?, pushedAt?}; `members/{mid}.notify` {tasks, social}; `push_tokens/{sha256(token)}` (модуль `shared/push`).
Наступні частини (P7): фінал, HR-звіти — за розділом 12 дизайну.

## Історія версій

- 2.71 (2026-12-01) — інцидент і захист: веб-деплої 01.12 11:22–12:35 зібрано без `--dart-define=API`, живий сайт ходив на `localhost:3000` («Не вдалося завантажити групи»); виправлено перезбіркою. Додано `tool/deploy_web.sh` (відмова при `localhost` у збірці). Перетягування фото на веб — у процесі.
- 2.70 (2026-12-01) — HR-звіт у PDF (`features/final/data/report_pdf.dart`, кнопка `report-pdf` у `ReportView` поряд із CSV). Дані ті самі, що в `GET /groups/:id/report` (лише організатор; для учасника — 403, тест у `final-report.e2e-spec.ts`): назва групи, тривалість гри, дата, залучення, відділи від 5 осіб, порівняння з попередньою грою, активність по днях, найпопулярніші й найчастіше пропущені завдання. Без імен і без номінацій фіналу (CSV їх теж не містить). Секції без даних не показуються. Мова файла — мова групи (`settings.language`), шрифт Roboto вбудований (кирилиця). Генерація на клієнті: дані вже є, бекенд і права без змін. Пакети: `pdf` (чистий Dart), `image` закріплено на 4.9.2 через `dependency_overrides`.
- 2.69 (2026-12-01) — QR-код запрошення (`features/groups/ui/invite_qr_card.dart`): картка під посиланням на екрані «Запроси учасників» (після створення групи і після заміни посилання): чорно-білий код (сканується за будь-якої теми), «Завантажити PNG» (аркуш 1024 px: назва групи, код, «Скануй, щоб приєднатися»; веб — завантаження, застосунки — аркуш поширення), «На весь екран». Посилання й правила приєднання без змін, бекенд без змін. Пакет `qr_flutter` (чистий Dart, без мережі).
- 2.68 (2026-12-01) — іконка «Скло» (`flutter_launcher_icons`).
- 2.67 (2026-11-30) — фінальні доробки редизайну. Посилання називають внутрішню вкладку: `/g/:id/panel?tab=overview|settings|members|santa|reports`, `/g/:id/rating?tab=journal` (`core/tab_links.dart`); сповіщення й пуш `pending_member` → `panel?tab=members`, `retention_warning` → `panel?tab=settings` (сервер: `push-notifier.ts`; Санта-пуші лишаються на `me`). `GroupLive.home` — одна `GroupHomeViewModel` на оболонку (профіль і панель ділять її). Темна тема: сила плям фону `GlassBackground.blobStrength` 0.4, світліші вторинний/акцентний/статусні тексти (контраст ≥ 4.5:1 на склі над серцем плями). Кнопка «Видалити групу» вимкнена, доки не відома назва групи (її вводять для підтвердження). Фото в переглядачі гортаються й мишею. CI сервера (`.github/workflows/server.yml`). Прибрано `inlineFilledButtonStyle` і подвійні рамки карток профілю. API не змінено, окрім маршрутів пушів.

- 2.66 (2026-11-30) — `.github/workflows/app.yml`: analyze `--fatal-infos`, перевірка невикористаних ключів перекладу (`app/tool/unused_l10n.dart`), усі тести на ubuntu і macOS (golden — лише macOS); потребує секрет `SHARED_LIB_DEPLOY_KEY` (read-only deploy key спільної бібліотеки, додає власник), без нього задачі лише попереджають. Golden-знімки 5 ключових екранів і Великого екрана (`test/goldens/screens/`). Видалено 11 невикористаних ключів l10n. `BigScreenBody` приймає `now` (лише для знімків). Поведінка застосунку не змінена.
- 2.65 (2026-11-30) — редизайн, крок 10: фінальний прохід. Великий екран показує топ-5; чип організатора без гри — назва групи; перемикач теми прихований у Telegram; `AppListRow` і місце в рейтингу — семантика; цілі онбордингу організатора на картках кроків (`StepItem.wrap`); 200% тексту: таблиця лідерів, картка дня, легенда. API й дані не змінено.
- 2.64 (2026-11-30) — редизайн, крок 9. Тема: `FilledButton` більше не нескінченної мінімальної ширини (64×54). Кнопки входу, привітання, списку груп, Санти й фіналу — `AppButton`; список груп — `AppListRow`. «Видалити групу» переїхало з профілю в «Панель → Налаштування гри» (небезпечна зона), «Видалити акаунт» лишилось у «Мій профіль → Дані та конфіденційність». Великий екран не змінювали. API й дані не змінено.
- 2.63 (2026-11-30) — редизайн, крок 8: окрема вкладка «Панель організатора» (`/g/:groupId/panel`, redirect `requireOrganizer`; шоста вкладка лише для організатора, `groupTabs`, `_tabNames`). Інструменти й список учасників переїхали з профілю в панель: смуга трьох кроків + п'ять вкладок. Профіль організатора тепер такий самий, як в учасника (вкладка «Я»). Санта в профілі — `SantaSummaryCard` зі станом із `GET santa`. API й дані не змінено.
- 2.62 (2026-11-30) — редизайн, крок 7: «Мій профіль» картками у два стовпці (`ProfileColumns`): профіль, Санта, «Як грати», сповіщення, «Мова та акаунт», «Дані та конфіденційність». Дії й API ті самі. Демо-групи wave 2–3 (organizerUid demo-preview-wave2, 4 групи) і preview-канали Hosting стерто з живої БД за рішенням власника; `server/scripts/demo-preview.ts` тепер працює й локально (`STORAGE=memory`, `DEMO_KEEP_RUNNING=1`).
- 2.61 (2026-11-30) — редизайн, крок 6. Рейтинг: `YourPlaceCard` («Ваша позиція: N місце») замість `MyPlaceCard`, вкладки `RatingTabs` («Таблиця лідерів» / «Мій журнал балів» — `PointsJournalPane`, той самий живий журнал, що й сторінка `/g/:id/points`), таблиця з заголовком і медалями, призи в `AppCard`. Тема: `AppThemeMode` (ключ `app_theme_mode` у SharedPreferences, за замовчуванням system), `ThemeMenuButton` у підвалі рейла, `ThemePicker` у профілі. `ConsentClaim`: у шелі з рейлом банер згоди стоїть у області вмісту. Календар: інспектор дня за замовчуванням — сьогодні (`defaultInspectorDay`). Дані й API не змінено.
- 2.60 (2026-11-30) — редизайн, крок 5: календар і переглядач. `DoorsGrid` — картки днів із назвою завдання, станом і міткою «Сьогодні» (були квадратні «двері»); `DaysLegend`, `DaysProgressLine` (дні, бали, місце; не для організатора, що не грає — `DayProgress.mine == null` для всіх днів), заголовок «Інспектор дня». Переглядач: `dayLabel` («День N · завдання») у заголовку верхньої панелі й під іменем автора (завдання береться з календаря), права панель `viewer-panel` (автор, лайк+перегляди в один рядок, коментарі зі скролом, поле внизу — `CommentsLayout`, «Поскаржитись» унизу), стрілки ‹ › (`PagerNavScope`, лише коли є сусідня фото й вікно ≥ 1024). Дані й API не змінено.

- 2.59 (2026-11-30) — редизайн, крок 4: стрічка й переглядач, плюс правки кроку 3. `feedColumnsFor`: 1/2/3/4 колонки при ширині < 640 / < 960 / < 1360 / далі (ширина поруч із рейлом). `FeedFiltersBar` на `AppChip` із чіпом «Усі фото» (скидає фільтри) і меню-чіпами дня й учасника. `ViewerKeys` + `PhotoPager.onClose`: ←/→ між фото, Esc закриває. `ConsentFrame` (`core/analytics/consent_banner.dart`): банер згоди стоїть під сторінкою (раніше перекривав нижній ряд), у `app.dart` замість накладки в `Stack`. «Виконати» — `AppButton` завширшки з підпис; закриті плитки сітки «Вже виконали» — лише замок (`BlurredPhotoTile.lockOnly`), пояснення про розмиття один раз над сіткою.

- 2.58 (2026-11-30) — редизайн, крок 3: вкладка «Сьогодні». `TabPage` приймає частки панелей (`primaryFlex`/`secondaryFlex`), «Сьогодні» — 13/7 (65/35). Права колонка: `TeamRatingCard` (5 лідерів, рядок глядача нижче, «Весь рейтинг» → вкладка «Рейтинг»; замінила `MyPlaceCard`), `MiniCalendarCard` («Календар гри»: дні з ✓/сьогодні/замком з `GameProgress`, «Відкрити календар» → «Календар»), події, `PrizesCard`. `DayPhotosSection` — сітка плиток (ім'я й час на плитці) із заголовком «Вже виконали N з M» (M — розмір групи з `GroupLive.progress`); `BlurredPhotoTile` зі значком замка й вмістом, що зменшується в малих плитках. Дані й API не змінено. Перетягування фото не робилось (не наявна функція).

- 2.57 (2026-11-30) — редизайн, крок 2: оболонка. `WindowSize` на брейкпоінтах 768/1280 (було 600/1024): до 767 — нижня панель, 768–1279 — рейл 72 px зі значками, від 1280 — рейл 240 px із підписами; `AdaptiveShell` більше не на `NavigationRail`, а на `ShellRail` + `ShellTopBar` (`core/ui/`). Верхня панель групи (`GroupTopBar`): назва групи, «День N з M», дзвіночок, мова (меню «як на пристрої / UA / EN»), «Керування групою» для організатора. Шапка рейла (бренд; перемикач груп для організатора з кількома групами), підвал (аватар, ім'я, роль). Вкладка учасника на широкому рейлі — «Мій профіль». Сторінки в оболонці з верхньою панеллю віддають їй свій AppBar і показують заголовок у вмісті; `WindowSizeBuilder` усередині оболонки дає розмір вікна. Перемикач теми не додано (чекає рішення власника), місце лишено.

- 2.56 (2026-11-30) — редизайн, крок 1 (задача 2026-11-30-redesign-desktop-mobile): дизайн-система. `GlassTokens` за spec власника: полотно `#F4F6FA` / `#0E121D`, primary `#131B2E` / світлий, розмиття 16, радіус 20, нові `accent`, `accentFill`, `onAccent`, `success`, `warning`; тінь картки м'якша. `core/design/`: `tokens` (відступи, радіуси, розміри каркаса, брейкпоінти 768/1280), `AppCard`, `AppButton` (кнопка завжди завширшки з підпис), `AppChip`, `AppListRow`, `AppTable`, `AppEmptyState`, `AppBanner`, `StepStrip`, `AppTabStrip`. `docs/design-system.md`, галерея й golden-знімки в тестах. Екрани ще не переведено на компоненти (кроки 2–9), `WindowSize` 600/1024 лишається до кроку 2.

- 2.55 (2026-11-30) — сторожа версії вебу (`core/update/`). Відкрита вкладка після деплою лишалась на старому JS (власник бачив екран організатора wave 1, у логах — шаблон запитів без /notifications, /standings, /feed). `BuildWatch` на старті читає ETag `main.dart.js` (`HttpBuildProbe`, HEAD із кеш-бастером), далі кожні 5 хв і при поверненні на вкладку; інший ETag — `NewVersionBanner` («Вийшла нова версія гри» + «Оновити», `reloadPage`). Недосяжний сервер нічого не каже. Лише веб. Вкладки, відкриті до цієї збірки, банера не мають — їх треба закрити вручну один раз.

- 2.54 (2026-11-30) — спільна бібліотека v0.10.1 / ks_push-v0.1.3: бульбашка підказок на широкому екрані не ширша за 480 px біля цілі (раніше на весь екран); застосунок нічого не міняв, лише піднято теги.

- 2.53 (2026-11-30) — виправлення живого вебу. Тема робить `FilledButton` на всю ширину (`Size.fromHeight`), а `Row` дає кнопці нескінченну ширину: сусіди зникали (кнопка згоди, «Далі» в підказках, текст у «Сповіщеннях»). `inlineFilledButtonStyle` (`core/theme/app_theme.dart`) — для кнопок у рядку; `AppTutorialHost` дає підказкам вузький стиль, а решті застосунку — власну тему; банер згоди — `Wrap` (на телефоні теж переповнювався). Фото в стрічці ≤ 420 px заввишки (`feedPhotoMaxHeight`); переглядач фото з 1024 px — фото й коментарі поруч (`viewer-details`), вужче — фото ≤ 60% висоти. Санта: `SantaView(isOwner)` — роль із сесії (раніше за `names != null`, тож при вимкненому Санті організатор бачив текст учасника); текст учасника «Організатор ще може запустити…». Тести `test/core/wide_screen_test.dart` (1440, 2560, телефон). Не виправлено: ширина самої підказки-бульбашки (рядок на весь екран) — у `ks_core`.

- 2.52 (2026-11-30) — веб хвиль 2–3 викладено на `commandvibe.karavanstudio.dev` (`main` f62fb7f); 42 завдання сезонних пакетів погоджено власником.

- 2.51 (2026-11-30) — ks_core v0.10.0 / ks_push-v0.1.2: веб App Check (reCAPTCHA Enterprise), `X-App-Platform` у кожному запиті, помилки вебу через `WebCrashSink` бібліотеки (власні `ConsoleCrashSink` і `installWebErrorHooks` прибрано).

- 2.50 (2026-11-30) — Android: upload-ключ `app/android/upload-keystore.jks` + `app/android/key.properties` під `.gitignore` (за замовчуванням у Gradle, `COMMANDVIBE_KEY_PROPERTIES` — перевизначення); перевірна AAB підписана upload-ключем.

- 2.49 (2026-11-30) — Тайний Санта: вилучення з дня обміну не скасовує Санту.

- 2.48 (2026-11-30) — Auth-запис учасника після відв'язки/вилучення видаляється, якщо не використовується; Тайний Санта <3 після жеребкування — скасування зі сповіщенням `santa_cancelled`.

- 2.47 (2026-11-30) — `AppConfig.recaptchaSiteKey`: публічний ключ сайту reCAPTCHA Enterprise для веб-App Check (домени живого сайту і Hosting); у запитах ще не використовується.

- 2.46 (2026-11-30) — консолі: App Check API і Crashlytics API увімкнено; App Attest для iOS зареєстровано у Firebase App Check; DeviceCheck не реєструємо; логи сервера — лише `missing`, без `invalid`/`error`.

- 2.20 (2026-11-28) — вхід організатора через Apple: сервер приймає `apple.com`, клієнт — `SignInMethod { google, apple }`, кнопка Apple, iOS entitlement.

- 2.19 (2026-11-28) — Android: release підписується upload-ключем із `~/keystores/commandvibe/key.properties` (або `COMMANDVIBE_KEY_PROPERTIES`), без нього release-збірка падає з поясненням; кроки — `docs/deploy.md`. Залежності ks_core `v0.9.1` і ks_push `ks_push-v0.1.1` замість коміту.

- 2.18 (2026-11-28) — App Check у клієнті: токен у кожному запиті з Android/iOS через ks_core `AppIntegrityClient`; iOS entitlement App Attest; веб — після ключа reCAPTCHA.

- 2.43 (2026-11-29): виправлення за наскрізним рев'ю (`report/report_20261129_0830.md`).
  - Сховища:
    - `CellRepository.transition(..., {absent})` — CAS і на відсутнє поле (вибір учасника на зборах);
    - `SantaRepository.change` і `GroupRepository.changeSanta` — транзакційне «прочитати-змінити» для записів і налаштувань Санти;
    - `GroupRepository.forgetPersonalInvitesOf` (на «Видалити мої дані»).
  - Фото: `PhotoUrlSigner` запечатує claims AES-256-GCM (IV з HMAC, тож у межах вікна посилання те саме); тип глядача `room` для великого екрана (`roomAccess`); `safeImageInput` — спільні межі декодування, ними користується й фото-аватар (`shrinkAvatar`).
  - Фінал і HR:
    - поза переліченими відділами лишається 0 або ≥5 людей;
    - назви завдань мовою групи, CSV екранує `\t\r`;
    - `finalVideoPath` стирається при «прибрати з фіналу», «Видалити мої дані» і вилученні;
    - `FinalService.rememberGame` викликається в `RetentionService.purge` перед стиранням.
  - Повтор: 409 `already_repeated`; нова група має `repeatOf`, і її стирання очищає `nextGame` старої.
  - Бали: джокер «подвоїти» і вікно сюрпризу дають два окремі записи `double`.
  - Призи: пусте місце зберігається як `''`, хвостові відкидаються.
  - Застосунок:
    - `LoaderStatus`; `NavigationRail(scrollable: true)`;
    - джокери перечитуються лише на `day.opened`, `joker.used`, `photos.revealed`, `submission.*`;
    - `ScreenVote` на великому екрані, де системний масштаб тексту множиться на масштаб кімнати;
    - захист від подвійного дотику на колесі людей.
- 2.42 (2026-11-29): «Нова гра з цією командою».
  - Сервер, `POST /groups/:id/repeat` (організатор, лише для завершеної гри, rate limit `write`, тіло `{startDate, name?}`), `game/repeat.service.ts`.
    - Створює нову групу-чернетку: ті самі налаштування (`approveNew`, `memberLimit`, `likesCountOnly`, `departments`, `cameraOnly`, `viewerNames`, мова), гра (`days`, `openTime`, `mode`, `categories`, `pack`), новий старт.
    - Організатора додано учасником, якщо він грав у старій.
    - Учасники, фото, бали, призи й Санта не переносяться. Дату перевіряє `CalendarService.parseGame` ще до створення групи.
    - Стара група отримує `nextGame: {groupId, name}` і подію `group.next_game`.
    - Активні учасники старої групи отримують сповіщення `new_game` (категорія `tasks`, сторінка today). Telegram-чат старої групи отримує повідомлення з посиланням-запрошенням.
    - Стара група стирається за своїм правилом.
  - Сервер, `POST /groups/:id/next-game/join` (учасник старої групи, rate limit `join`, тіло `{consent:{version}}`), `MembersService.joinNextGame`.
    - Створює учасника нової гри з його власним ім'ям, вбудованим аватаром і відділом, якщо такий є в новій. Згода нова.
    - Помилки: 404 `no_next_game`, 410 `invite_closed`, 409 `name_taken`, 422 `consent_required`, `group_full`.
  - Клієнт:
    - `features/repeat/`: `ApiRepeatRepository` (`ServicesScope.repeat`), `RepeatGameCard` у фіналі організатора (назва й дата, далі `/g/<new>/invite`), `NextGameNotice` у `GroupNotices` для учасників;
    - вхід після діалогу з умовами: `/pin` або `/waiting`;
    - `GroupSummary.nextGameName`, `NotificationKind.newGame`.
- 2.41 (2026-11-29): довідка та порожні стани.
  - `core/ui/status_message.dart`: `StatusMessage` (іконка, заголовок, пояснення, одна дія). Сам прокручується, коли висота обмежена, а всередині списку вкладки ні.
  - `LoadFailedMessage`: «Не вдалося завантажити» і кнопка «Спробувати ще раз». Стоїть на стрічці, рейтингу, календарі, сповіщеннях, журналі балів, Санті, фіналі, HR-звіті й редакторі призів. Для Санти додано `SantaViewModel.reload`.
  - Порожні стани:
    - стрічка (`FeedEmptyState`): коли відкриваються фото, кнопка «До завдання дня»; якщо все сховав фільтр — «Скинути фільтр»;
    - рейтинг до першого дня: за що бали, кнопка «Як нараховуються бали»;
    - календар без гри (`DaysNoGame`): організатору — «Налаштувати гру», учаснику — «організатор готує»;
    - сповіщення: що тут з'явиться.
  - Довідка `features/help/help_view.dart`, публічний маршрут `/help/player|organizer`, кнопки на вкладці «Я» / «Група».
    - Для учасника: щодня, бали (10, +5/+3/+2, −2 за день запізнення, щонайменше 4, лайки до +5, мета 80% +3), розкриття фото (своє фото або 9:00 через два дні), джокери (3 дні поспіль), режими, Санта.
    - Для організатора: старт, під час гри, фінал і звіт.
  - Логіку сервера не змінено.
- 2.24 (2026-11-29) — адаптивний макет. Межі ширини задано в одному місці: `core/ui/window_size.dart`, `WindowSize.compact|medium|expanded` (<600 / 600–1023 / ≥1024), `WindowSizeBuilder` на `LayoutBuilder`. Що змінилося:
  - `AdaptiveShell`: нижня панель → рейка (від 600) → рейка з підписами (від 1024).
  - `TabPage(secondary:, maxWidth: 720)`: на ≥1024 `secondary` стає правою панеллю (разом до 1280), на вужчих екранах іде під основним вмістом.
  - «Сьогодні»: праворуч моє місце й події.
  - «Календар»: на ≥1024 вибраний день показується праворуч (`DayDetails`), а не в аркуші.
  - «Стрічка»: `feedColumnsFor` — 1 колонка до 1024, 2 до 1400, далі 3.
  - «Я/Група»: ширина до 640.
  - `showAdaptiveSheet`: нижній аркуш на телефоні, центрований діалог до 560 px на ширших екранах. Через нього йдуть день, каталог, своє завдання, лайки, аватар, надсилання фото й причина скарги.

  На телефоні вигляд не змінився.
- 2.23 (2026-11-29) — перевірка полів: `core/forms/field_rules.dart` (`checkText(max)`, `checkPin`, `checkInvite`, `fieldProblemText`; текст обрізається, рядок із пробілів вважається порожнім). Використовується у формах:
  - приєднання — ім'я ≤40;
  - «Я вже в грі» — ім'я ≤40 і PIN із 4 цифр, без запиту на сервер, доки форма невалідна;
  - PIN;
  - створення групи — назва ≤60;
  - своє завдання — назва й опис;
  - запрошення на привітальному екрані.

  Помилка показується під полем; серверні `invalid_name` і `pin_must_be_4_digits` — зрозумілим текстом. Сервер:
  - `/join` і `/join/returning` відмовляють, якщо ім'я не рядок (422 `invalid_name`); `/join/returning` перевіряє ім'я й PIN до пошуку учасника;
  - `POST /groups` з назвою, що не є рядком, — 400 `invalid_name` (раніше 500);
  - `notifications/read` з неправильним `ids` — 400 `invalid_ids`;
  - `me/avatar` без поля `avatar` — 400 `invalid_avatar`.

  e2e `body-validation` шле сміттєві тіла на кожен ендпоінт із тілом.
- 2.22 (2026-11-29) — підтвердження руйнівних дій: `core/ui/confirm_dialog.dart` (`confirmDestructive`: що зникне, червона кнопка з дієсловом, «Скасувати» у фокусі; `typeToConfirm` вимикає кнопку, доки не введено слово, без урахування регістру й пробілів). Діалог мають: видалення коментаря, приховування фото за скаргою, вилучення учасника, відхилення заявки, вихід (учасник і організатор), «Видалити мої дані» (+ «ВИДАЛИТИ»/«DELETE»), видалення групи (+ назва групи), видалення акаунта (+ «ВИДАЛИТИ»/«DELETE»). Без діалогу: лайк (перемикач), «Відхилити скаргу» (фото лишається).
- 2.21 (2026-11-28) — решта Minor фінального рев'ю (див. розділи «Telegram» і «Видалення груп»).
- 2.17 (2026-11-28) — виправлення за фінальним рев'ю (Fable): автостирання лише після обох попереджень і не раніше 7 днів після першого; нічні повідомлення бота — о 08:00; непридатний `initData` не блокує вхід; згода обов'язкова на сервері; індекс унікальності Telegram, відв'язка при вилученні/скиданні PIN, транзакційний `/connect`, ім'я бота; видалення записів сесій; хвилі видалення файлів; посилання політик у застосунку; діалог видалення акаунта без хибного «груп немає»; VAPID-ключ веб-пушу.

- 2.14 (2026-11-28) — P7: чекбокс згоди й посилання на політики (`AppConfig.privacyUri/termsUri`, версія згоди `2026-12`), `AppAnalytics` + банер (збір вимкнено, доки не погоджено; події `join_group, photo_submitted, like_given, comment_added, push_enabled, data_deleted` без параметрів; на Android/iOS збір вимкнено в маніфесті/plist), «Видалити мої дані» (сервер + кнопка в «Я»), перемикач аналітики; вкладки відкриваються через `go` (виправлено debug-assertion go_router); пуші перенесено на пакет ks_push (шар `core/push/push_gateway.dart`), залежності закріплено на коміті тега v0.9.0; `docs/launch-checklist.md`.
- 2.13 (2026-11-28) — P6a: список сповіщень на сервері й дзвіночок, пуші (FCM) для iOS/Android/веб, налаштування «завдання»/«лайки й коментарі», тихі години 22–08, ліміт 3 на добу, вечірнє нагадування, `aps-environment`; залежності ks_core v0.8.0, ks_server v0.4.0 (push).
- 2.12 (2026-11-28) — P5: лайки (голоси) і коментарі під відкритими фото, журнал балів `computePoints` за таблицею розділу 9 (не в P5: джокери, «раптова клітинка», фінальний приз), рейтинг і «прихильники» з журналу, `likesCountOnly`, екран «Журнал балів», нові події `like.changed`, `comment.created|deleted`; заміна фото й вилучення учасника чистять лайки й коментарі.
- 2.11 (2026-11-28) — каталог завдань: власник погодив 28.11, прибрано 7 завдань (Рукавиці, Руки команди, Чашки команди, Командна гра, Ланцюжок шарфів, Дзеркальна поза, Літера на двох), тексти 14 завдань і «для кого» 4 завдань — дослівно зі знімка власника; мінімум на категорію в тесті 29 (у «командне» 29); прибрані завдання лишаються в `retiredCatalog` лише для показу в раніше створених календарях.
- 2.10 (2026-11-28) — P4: п'ять вкладок із реальними даними (Сьогодні: хід дня, моє місце, події з realtime; Календар: сітка дверцят і шторка дня; Стрічка: фільтри, пагінація, гортання на весь екран; Рейтинг: живі місця зі стрілками; Я/Група: аватар, бали, PIN, інструменти організатора), колекція з 24 аватарів, сервер: progress, feed, standings, avatar; підпис iOS командою 8RTTR2Y32B.
- 2.9 (2026-11-27) — залежність `ks_core` v0.7.0: вхід Google організатора через `AuthService`/`FirebaseAuthService` (`KsOrganizerSignIn`), на Android/iOS — рідний вибір акаунта Google (`google_sign_in` 7; web client ID і iOS client ID — у `ks_organizer_sign_in.dart`, URL-схема в `Info.plist`), на вебі — popup із переходом на redirect; прямий `firebase_auth` прибрано. Токен Firebase лише обмінюється на сесію API, тому `AuthHttpClient` не потрібен. Контракт-тест імен: `ALREADY_EXISTS` → `NameTakenError`.
- 2.8 (2026-11-27) — «Мої групи»: `GET /groups`; після входу організатор потрапляє на `/org/groups` (немає груп → створення, одна → одразу в неї, кілька → список; з групи — іконка «Мої групи» → `/org/groups?all=1`); екран `/g/:id/invite` видає нове посилання через `invite/rotate` (старе перестає діяти; посилання не відновлюється, бо зберігається лише хеш).
- 2.7 (2026-11-27) — P3: фото (обробка sharp, EXIF, розмиття), доступ `decidePhotoAccess`, підписані посилання `/p/`, розкриття о 9:00, скарги й приховування, видалення даних при вилученні учасника; гра завершується після розкриття останнього дня.
- 2.6 (2026-11-27) — P2: календар, «авто щодня» і рулетка, двигун гри, `/internal/tick`, картка «Сьогодні».
- 2.5 (2026-11-27) — P1 перевірено власником на проді.
- 2.4 (2026-11-27) — веб на живому сайті; пакет `com.*`; App Links і Universal Links.
- 2.3 (2026-11-27) — перший деплой API; `FIRESTORE_DATABASE`.
- 2.2 (2026-11-26) — каталог завдань v2 (див. `content/`).
- 2.1 (2026-11-26) — виправлення за фінальним рев'ю P1 (див. вище); App Links / Universal Links підключено у 2.4.
- 2.0 (2026-11-26) — P1: сервер (сесії, вхід організатора, групи, приєднання, PIN, realtime, App Check, сторінка запрошення), застосунок Web/Android/iOS (вхід, створення групи, приєднання, PIN, живий список), каталог 76 завдань, скрипти деплою.
- 1.0 (2026-11-26) — перший огляд за дизайном; коду не було.

## Спостережуваність (v2.39)

- **Логи сервера.** На Cloud Run (`K_SERVICE`) — `JsonLogger` (`common/observability.ts`): JSON зі `severity`, `requestId`, `logging.googleapis.com/trace`.
  - `requestLogger` дає кожному запиту `x-request-id` і пише рядок `event=request`: шаблон маршруту, статус, `durationMs`, тег групи (12 символів SHA-256, без id).
  - Події: `tick` (durationMs, groups, failed), `tick_step_failed` (step), `retention_failed`, `video_failed` / `video_rendered`, `telegram_send_failed` (status).
  - `logEvent` мовчить поза Cloud Run (крім `LOG_EVENTS`).
  - Повідомлення про помилки — з тегом групи замість id.
- **Метрики** (log-based, створено на живому): `cv_http_5xx`, `cv_request_latency`, `cv_tick_duration`, `cv_tick_step_failed`, `cv_retention_failed`, `cv_video_failed`, `cv_telegram_send_failed` (конфіги `ops/metrics/`).
- **Сигнали** — лише конфіги `ops/alerts/*.yaml` без каналів; створює власник (`docs/ops.md`).
- **Клієнт.** `Telemetry.install` з ks_core на всіх платформах: Android/iOS — Crashlytics; веб — `WebCrashSink` бібліотеки (консоль, хуки помилок, кожен тип/місце раз за сесію, до 20). `webCrashSinkFor(analytics)` робить з кожного звіту подію GA4 `app_exception` без параметрів і лише за згодою (тип і місце помилки лишаються в консолі).
- `docs/ops.md`: пошук за `requestId`, значення метрик, пороги, обмеження API-ключів. Firebase App Check API і Crashlytics API увімкнено 2026-11-30.

## Безпека (v2.38, аудит перед запуском)

- **Ліміти частоти** (`common/rate-limit.ts`, `@RateLimit(policy)`, `RateLimitGuard` після `AuthGuard`): учасника з сесією рахує за сесією, незнайомця — за останньою адресою в `X-Forwarded-For`; у пам'яті екземпляра, відповідь 429 `rate_limited` з `Retry-After`. Ліміти:
  - signIn 20/хв;
  - join 20/хв (`/join`, `/join/returning`, `/join/account`, `/join/telegram`);
  - upload 12/хв (фото, власний аватар);
  - write 30/хв (коментарі, створення групи);
  - complaint 10/хв;
  - link 10/хв (персональні посилання, ротація запрошення, екран, Telegram-коди);
  - video 3 за 10 хв.

  PIN, як і раніше, блокується після 5 помилок на 15 хв. У тестах ліміти вимкнено (`createTestApp({ rateLimits: true })` вмикає їх).
- **Матриця доступу** (`test/access-matrix.e2e-spec.ts`): маршрути беруться з метаданих Nest. Кожен непублічний маршрут групи B з сесією учасника чи організатора групи A має дати 401/403/404; кожен маршрут організатора з сесією учасника тієї ж групи теж. Новий маршрут автоматично потрапляє в першу перевірку.
- **Анонімність Санти.** Ключ сповіщення-підказки більше не містить id дарувальника (раніше той потрапляв в id запису стрічки сповіщень).
- **Загальний вид групи** (`groupView`) не віддає `prizes` (лише через `/prizes` за правилом «показувати одразу») і `screenSecretHash`. Великий екран не показує голос, кнопку завершення голосування і пару організатора, що грає.

## Фінальне відео (v2.37)

- `POST /groups/:id/final/video` (організатор, гра завершена) збирає MP4 і повертає `{seconds, photos, size}`; `GET /groups/:id/final/video.mp4` віддає файл. Файл лежить у `groups/{g}/final/video.mp4`, тому автостирання групи прибирає й відео.
- План (`final/video-plan.ts`): титр → найпопулярніше фото кожного дня з підписом «День N · завдання» (до `maxCaption` = 46 символів) → «Топ-3» за мовою групи → кінцевий кадр із логотипом. Тривалість 30–60 с: за браком місця лишаються найпопулярніші дні в порядку днів.
- Рендер (`final/video-render.ts`): кадри 1280×720 через sharp (SVG-текст, шрифти DejaVu в образі), склейка ffmpeg у H.264 `yuv420p` 25 fps з `+faststart`. ffmpeg є в `server/Dockerfile`, шлях змінюється через `FFMPEG_PATH`.
- Рендер іде в запиті організатора, бо Cloud Run гальмує процесор після відповіді. На екземплярі одночасно лише один рендер, інакше 429 `video_busy`.
- Локальний sharp на macOS SVG-текст не малює, тож кадри перевірено в робочому Docker-образі.
- «Не показувати у фіналі»: автор вмикає на своєму фото (`PUT /groups/:id/days/:day/submission/final {hidden}`, поле `submission.hideFromFinal`). Таке фото не потрапляє у відео, колаж і номінацію «найпопулярніше фото».

## «Лише з камери» (v2.36)

- Налаштування групи `cameraOnly` (`PATCH /groups/:id/settings {cameraOnly}`). День фото віддає `cameraOnly`: застосунки iOS і Android показують лише камеру. Веб галерею не ховає, бо браузер не дає цього гарантувати, лише пояснює, що режим діє в застосунку.
- Сервер під час завантаження позначає `flags.offRule`, коли режим увімкнено, а фото не з камери (`source` ≠ `camera`) або EXIF-дата раніша за відкриття дня. Фото без EXIF не позначається, щоб не звинуватити чесного гравця. Організатор бачить позначку «Не з камери» в модерації фото (`moderation.offRule`). Правило фіксується в момент завантаження.

## Розширений HR-звіт і сезонні пакети (v2.35)

- **HR-звіт** (`GET /groups/:id/report`, CSV `report.csv`): до залученості додано `averageShare` (середня частка виконань за день). Кожен день має `likes` і `change` — зміну частки щодо попереднього дня, у відсоткових пунктах.
- **Відділи.** `departments: {items, hidden}`: лише відділи з `minDepartment` = 5 активних гравців і більше (§10, щоб нікого не вирізнити); менші тільки рахуються в `hidden`.
- **Порівняння з попередньою грою.** `previous` — попередня завершена гра організатора: назва, дата завершення, дні, активні, `playedShare`, `averageShare`, фото. Підсумок гри (лише групові числа) пишеться на запис організатора (`organizer.gameSummaries`, до 10, `saveGameSummary`), коли він відкриває звіт завершеної гри. Тому порівняння переживає стирання груп через 30 днів, а стирається разом з акаунтом організатора. `upsert` організатора тепер в обох сховищах зберігає поля, яких немає в записі.
- **Сезонні пакети.** `GameSettings.pack`: `spring`, `summer` або `teambuilding`; без поля — новорічна база.
  - По 14 завдань UA + EN (`content/task-packs.data.ts`) за тими самими правилами вмісту, що й база: тест `task-catalog.spec` проганяє правила по базі разом із пакетами. Базові 164 не змінювалися.
  - Завдання пакета йдуть першими при автопідборі й для «Інше», потім база за темами.
  - Пакети є в пошуку каталогу.
  - Клієнт: чипи «Пакет завдань» у налаштуваннях гри.

## Прив'язка акаунта учасника і перегляди фото (v2.34)

- **Прив'язка Google/Apple.** Учасник у «Я» → «Вхід з нового пристрою» прив'язує Google або Apple. Клієнт бере Firebase ID token тим самим `OrganizerSignIn` і одразу виходить з Firebase, бо доступ учасника — це серверна сесія. Маршрути:
  - `POST /groups/:id/me/account {idToken}` — лише `google.com` / `apple.com`, інакше 422 `provider_not_supported`; один акаунт — один учасник групи, інакше 409 `account_taken`;
  - `GET /groups/:id/me/account` → `{provider}`; `DELETE /groups/:id/me/account`;
  - `POST /join/account {token, idToken}` — вхід з нового пристрою за посиланням групи, без PIN; не прив'язано — 404 `account_unlinked`.

  Поле `member.account {uid, provider, linkedAt}` клієнтам не віддається. Скидання PIN організатором, вилучення і «Видалити мої дані» прибирають прив'язку.

  **Auth-запис (v2.48, рішення власника 30.11).** Після відв'язки, скидання PIN, вилучення, «Видалити мої дані» і стирання групи `AccountRelease.release(uid)` видаляє запис у Firebase Auth, якщо uid не є організатором і не прив'язаний до жодного не вилученого учасника в будь-якій групі (`MemberRepository.accountInUse`; у Firestore — collection-group запит `members.account.uid`, індекс у `firestore.indexes.json`). Помилка або відсутній індекс — запис лишається, дія користувача не падає, у лог — лише код помилки. Індекс — у базу `commandvibe` через gcloud (`docs/deploy.md`, «Індекси Firestore»). Відомі межі: вікно між перевіркою і видаленням (одночасна нова прив'язка того самого uid — людина входить PIN і прив'язує знову); збій «Видалити мої дані» між зняттям прив'язки і звільненням лишає запис. Повторний вхід Google/Apple після видалення дає новий uid, тож старий токен — 401, а новий — 404 `account_unlinked`. Веб-переадресація: `AccountLinker` ставить прапорець `pending_account_sign_in` (`link:<groupId>` або `login:<token>`), і екран завершує дію, коли сторінка повертається.
- **Перегляди фото** (§6а). Відкриття чужого повного фото на весь екран — `POST /groups/:id/days/:day/submissions/:memberId/view`. Рахується раз на глядача; не рахуються автор, організатор, що не грає, і розмите фото. Записується `submission.viewers {memberId: першийРаз}`, тож заміна фото починає перегляди заново.
  - Автор бачить у своєму фото `views: {count, total, names?}`: «Переглянули N з M», а торкання показує імена.
  - Налаштування групи `viewerNames` (за замовчуванням увімкнено; вимкнено — лише кількість). Організатор списків не бачить.

## Режими гри і джокери (v2.33)

- **Режими** (`GameMode`): `auto`, `roulette`, `meeting`, `relay`, `comeback`, `vote`, `surprise`, `pairs`; організатор обирає в налаштуваннях гри зі списку з підказками.
  - **Естафета:** обирає той, хто першим надіслав видиме фото вчорашнього дня вчасно (до 24 год від відкриття); далі звичайне вікно 3 год і рулетка. День 0 або ніхто — звичайний зважений вибір.
  - **Шанс відігратися:** обирає активний гравець із найменшими балами (рівні — зважений вибір серед них). Бали рахуються тією ж `computePoints` через спільне `pointsInputOf` (`points/points-input.ts`).
  - **Голосування:** у час відкриття клітинка переходить у `voting` з 3 закритими днями-картками (лише категорії або «своє завдання»); голос до 10:00 за часом групи, щонайменше година (`voteDeadline`). `POST /groups/:id/vote {option}` (голос можна змінити), `POST /groups/:id/vote/close` (організатор). Перемагає найпопулярніша картка (рівність і порожнє голосування — випадково), її завдання стає сьогоднішнім (`openBySpin`). Події `vote.started`, `vote.cast` (лише кількість), `vote.closed` (`counts`). Голоси зберігаються `castVote` транзакцією, по полю на виборця.
  - **Раптова клітинка:** у час відкриття витягається прихований момент `surpriseAt` до 18:00 (або 2 год після відкриття, якщо воно після 16:00); день відкривається тоді з пушем, на клітинку пишеться `doubleUntil` = відкриття + 2 год, фото до цього моменту отримують подвоєння (+10, вид `double`). Пропущений день відкривається одразу.
  - **Парне завдання:** день відкривається у звичайний час, гра ділить активних гравців на пари (непарна кількість — одна трійка), спершу тих, хто ще не був разом (`drawPairs`); «Сьогодні» показує `myPair`.
- **Джокери:** кожні 3 дні поспіль, виконані у свій день, дають джокер (перераховується з фото, `joker-earnings.ts`; пропущений джокером день не рахується і не рве серію). Витрати на учаснику: `jokers: {used: [{dayIndex, kind}], given, received}` (транзакції `spendJoker`, `giftJoker`). `GET /groups/:id/me/jokers` → `{available, nextIn, streakLength, used, today?}`; `POST /groups/:id/me/jokers {kind: skip|double|gift, to?}`. Пропуск — лише сьогодні і до фото: +10 (вид `skip`) поза гонкою, спільною ціллю й лайками; подвоєння — +10 за сьогоднішнє фото; один джокер на день; подарунок — іншому активному гравцю групи. Подія `joker.used`. Застосунок: картка «Джокери» на «Сьогодні».

## Підготовка до запуску (v2.32)

- **Воронка GA4** (лише за згодою, без персональних даних): `group_created`, `invite_shared`, `streak_3_days` (раз на групу), `nudge_sent`, `reminder_opened` (відкриття з пушу нагадування чи «Штурхнути»). `AppAnalytics.logOnce` запам'ятовує подію в `analytics_once_<name>_<key>`.
- **Онбординг організатора:** при першому відкритті «Я» власник групи бачить три підказки ks_core `TutorialHost` над «Запросити», «Календар», «Призи» (`core/onboarding/onboarding.dart`, id `organizer_welcome`, UA/EN). Пройдено — ключ `ks_tutorial_done_organizer_welcome`.
- **Доступність:** при 200% тексту на телефоні 360 px нічого не обрізається (діалоги підтвердження прокручуються, рядки HR-звіту переносяться); фото мають підписи для екранного читача («Фото: ім'я»); контраст тексту ≥ 4.5:1 закріплено тестом для обох тем.
- **Веб:** `Cache-Control: no-cache` на всьому хостингу — браузер перепитує ETag (304), тож після деплою не тримає старий `index.html` з новим `main.dart.js`; довгого кешу немає, бо Flutter перезаписує файли (шрифт іконок, wasm) під тими самими назвами. Заставка (`#splash` у `index.html`) замість білого екрана, прибирається у власному `web/flutter_bootstrap.js` після першого кадру. Фото стрічки дня й стрічки декодуються під розмір показу (`cacheWidth`). main.dart.js — 4.2 МБ (1.2 МБ gzip).
- **Тік:** групи обробляються по 25 одночасно (`common/limited.ts`, `mapLimited`), нагадування — по 25 груп і по 10 учасників у групі. Навантажувальний тест `npm run test:load` (200 груп × 20, 20 мс на звертання до сховища): тік з відкриттям дня 49 с → 2.1 с, звичайний 18 с → 0.9 с, вечірній з нагадуваннями 204 с → 2.0 с; 4000 WebSocket отримують `day.opened`.
- **Telegram:** `PacedTelegramApi` — не більше 25 повідомлень на секунду на весь бот (ліміт Telegram ~30/с), для оголошень у групах і особистих повідомлень.
- **Тести:** e2e — таймаут 30 с, воркерів — половина ядер, sharp у тестах на 2 потоках (раніше під паралельним навантаженням падали таймаути 5 с); `check.sh` друкує назви тестів, що впали. Контрактні id: випадкова частина + лічильник фіксованої ширини; Firestore-контракт — 30 с на тест.

## Профіль: фото-аватар, персональні посилання, Mini App, ZIP (хвиля 2, v2.31)

- **Фото як аватар.** `PUT /groups/:id/me/avatar-photo` (`AvatarPhotoService`, `sharp`: обертання за EXIF, 256×256, JPEG без метаданих) зберігає `groups/{g}/avatars/{m}/{version}.jpg`. `Member.avatar = "photo:/avatars/{g}/{m}/{version}.jpg"`.
  - `GET /avatars/:g/:m/:file` — публічний (неочевидна версія, `immutable`). Віддає файл, лише поки це поточний аватар активного учасника.
  - Організатор: `POST /groups/:id/members/:m/avatar/reset` (модерація). `PUT me/avatar` не приймає `photo:` від клієнта.
  - Файли стираються в `deleteMemberData` і разом із групою.
  - Клієнт: `MemberAvatar` показує `NetworkImage` для `photo:`; в аркуші аватара — «Своє фото»; в організатора — «Прибрати фото» з підтвердженням.
- **Персональні посилання.**
  - `POST /groups/:id/personal-links {names[≤100]}` віддає `[{name, url: <app>/j/<groupId>_<secret>}]`; зберігаються лише хеші (`groups/{g}/personalInvites/{hash}`). `GET` — список «ім'я / приєднався».
  - `openInvite` розпізнає персональний токен (43 символи): діє при закритому загальному посиланні, учасник одразу активний і з цим ім'ям, використати можна один раз (`usePersonalInvite`, транзакція; повторно — 410 `personal_link_used`).
  - Попередній перегляд віддає `personalName`. Клієнт: ім'я в формі приєднання заблоковане; екран «Персональні посилання» для організатора (імена по рядку, «Копіювати всі»).
- **Mini App під Telegram.** `TelegramLaunch.theme` з `tgWebAppThemeParams` (`bg_color`, `button_color`). `telegramTheme()` — «Скло» відповідної яскравості на тлі Telegram з кольором кнопки.
- **ZIP моїх даних.** `GET /groups/:id/me/export` (`ExportService`, власний `zipFiles` без стиснення, імена UTF-8). У ZIP: `profile.json`, `points.json`, `comments.json` (лише свої), `photos/day-NN.jpg`. Клієнт: «Завантажити мої дані (ZIP)» у «Я» (`file_saver`).

## Англійська (хвиля 2, v2.30)

- **Інтерфейс і каталог** перекладено повністю. `app_en.arb` має всі ключі. Тест каталогу перевіряє, що в кожного завдання є англійські назва й опис без кирилиці.
- **Мова застосунку** (`core/locale/app_language.dart`, `AppLanguage`): «як на пристрої / Українська / English» у «Я» (`LanguagePicker`). Вибір зберігається в SharedPreferences (`app_language`) і задає `MaterialApp.locale`.
- **Мова групи** (`GroupSettings.language`, `languageOf(group)`; старі групи — `uk`). Від неї залежать пуші й приватні повідомлення (`push-notifier` `texts[kind][lang]`), повідомлення бота в чат (`TelegramAnnouncer`) і сторінка запрошення `/j/` (`invitePageHtml(language)`, `<html lang>`).
  - Група створюється мовою, якою користується організатор (`POST /groups {language}`); змінити — `PATCH settings {language: 'uk'|'en'}`. Клієнт: «Мова групи» в інструментах організатора.
  - Відповіді бота на `/connect` і `/start` двомовні, бо групу там заздалегідь не відомо.

## Фінал і HR-звіт (хвиля 2, v2.29)

- **`GET /groups/:id/final`** (`FinalService`) — лише після завершення гри (інакше 409 `not_finished`).
  - Топ-3 за балами (нічиї мають той самий ранг).
  - Номінації: «найшвидший» — найбільше перших місць за швидкістю; «найпопулярніше фото» — найбільше лайків від інших активних; «глядацькі симпатії» — найбільше прихильників. Номінації без єдиного переможця не видаються.
  - Призи відкриваються для всіх. У відповіді немає `memberId`.
- **`GET /groups/:id/final/collage`** — JPEG-сітка до 12 найпопулярніших фото (4 колонки по 400 px) зі смугою-водяним знаком «CommandVibe · <група>» (SVG-текст). У Docker-образі є `fonts-dejavu-core`.
- **`GET /groups/:id/report` і `/report.csv`** (лише організатор), без жодної людини:
  - залучення — приєдналось, активні, виконали хоч одне, частка;
  - активність по днях — виконали з активних;
  - рейтинг завдань — виконання й лайки.

  У CSV клітинки, що починаються з `= + - @`, екрануються.
- **Клієнт:**
  - `features/final/`: екран `/g/:id/final` (переможці з призами, номінації, колаж і «Поділитися»; вхід — «Підсумки гри» на «Сьогодні» після кінця) і `/g/:id/report` («HR-звіт» в інструментах організатора, «Завантажити CSV»).
  - `core/platform/file_saver`: веб — завантаження, застосунки — меню «Поділитися».
  - `ApiClient.getBytes/getText` — для відповідей, що не є JSON.

## Стрічка, події, сповіщення (хвиля 2, v2.28)

- **Стрічка.** `GET /groups/:id/feed?popular=1` — найбільше лайків згори, при рівних — новіші. Одна сторінка без `next`, бо лайки змінюються під час гортання. Клієнт: чіп «Найпопулярніші» (`FeedFilter.popular`), який не скидається, коли змінюються інші фільтри.
- **Події дня.** `EventsViewModel.standingsChanged` стежить за живим рейтингом: коли перше місце займає хтось один і новий, з'являється подія `newLeader` («Олена — тепер на 1-му місці!»). Нічия нічого не пише, перше читання лише запам'ятовує лідера.
- **Особисті нагадування в Telegram** (за згодою).
  - `POST /groups/:id/me/telegram-dm` віддає `https://t.me/<бот>?start=d_<групa>_<учасник>_<секрет>` (≤64 символи, діє 1 год, одноразово; зберігається хеш у `Member.telegramDmLink`).
  - Вебхук приймає `/start <param>` лише в приватному чаті і пише `Member.telegramDm {chatId}`.
  - `DELETE` відв'язує чат; вилучення учасника й «Мої дані» теж його стирають.
  - `PushNotifier` після пушу шле в приватний чат особисті види (`my_turn`, `reminder`, `nudge`, `santa_drawn`, `santa_hint`) через `PERSONAL_MESSENGER` (`TelegramDmService`) з посиланням на застосунок. Враховуються категорії й тихі години 22–08; бот заблоковано (`gone`) — чат забувається.
  - `GET notification-settings` віддає `telegramLinked`.
  - Клієнт: у картці сповіщень — «Нагадувати в Telegram» / «Вимкнути» і пояснення тихих годин.

## Режим зборів і великий екран (хвиля 2, v2.27)

- **Режим гри `meeting`** (у налаштуваннях гри — «Збори»).
  - О годині відкриття день переходить у `picking` без гравця, що обирає (`awaitMeeting`, подія `roulette.waiting` без `pickerMemberId`).
  - Організатор (`today.day.canStartWheel`) натискає «Запустити рулетку учасників» → `POST /groups/:id/roulette/pick-member`.
  - Сервер обирає гравця (`pickPicker`: хто рідше обирав) і пише `Cell.memberSpin {startAt, durationMs, candidates ≤12 (meetingWheel), winnerIndex}`. Подія `roulette.member`, обраному — `my_turn`.
  - Усі бачать колесо з іменами одночасно (та сама `RouletteMotion`). Далі обраний крутить дверцята, як у режимі «Рулетка». Не обрали за 3 год — обирає гра.
  - Клієнт: стан `TodayPickingPeople`, `RouletteWheel(labels:)`.
- **Великий екран.**
  - `POST /groups/:id/screen` (організатор) — нове посилання `<app>/screen/<groupId>.<secret>`; зберігається лише `Group.screenSecretHash`, а нове посилання вимикає старе. `DELETE` вимикає посилання.
  - `GET /screen/:token` — публічний, лише читання (`ScreenService`). Віддає назву групи, «Сьогодні» як для гравця (`today(..., {asScreen: true})`: без завдань наперед), хід дня, 5 лідерів. Без `memberId`, позначок «моє» і `pickerMemberId` (лише `pickerChosen`); на колесі — тільки імена.
  - Клієнт: маршрут `/screen/:token` без сесії (`BigScreenView`) опитує сервер кожні 3 с і програє обидва колеса. На ≥1024 — дві панелі: ліворуч завдання або колесо, праворуч хід дня й лідери. Банера згоди на цьому маршруті немає.
  - Картка «Великий екран» в інструментах організатора: отримати, оновити або вимкнути посилання, копіювати.

## Призи, «Штурхнути», спільна ціль (хвиля 2, v2.26)

- **Призи.** Зберігаються в `Group.prizes {places[≤3], fastest?, popular?, sympathy?, showNow}`, назви ≤60 символів, порожні відкидаються.
  - `PUT /groups/:id/prizes` — лише організатор; невалідні дані → 400 `invalid_places` або `invalid_prize`.
  - `GET /groups/:id/prizes`: організатор бачить усе. Учасник бачить призи, якщо `showNow` або гру завершено; інакше отримує `{hidden: true}`. Без жодного призу — порожній список без «сюрпризу».
  - Клієнт: `features/prizes/`. `PrizesCard` на «Рейтингу» (права панель на ≥1024), «Призи — сюрприз…», коли приховано. Редактор `/g/:id/prizes` — з інструментів організатора.
- **Штурхнути.** `POST /groups/:id/nudge` (`NudgeService`, модуль прогресу):
  - гравець анонімно штурхає всіх активних, хто ще не виконав завдання останнього відкритого дня;
  - відповідь — лише кількість (`{nudged}`), без імен;
  - відправник може штурхнути раз на день (`Member.nudgedDay`, 409 `nudge_used`), кожен отримує не більше одного штурхана на день (ключ `nudge_<day>`);
  - організатор, який не грає, — 403;
  - `GET progress` віддає `nudgedToday`; сповіщення `nudge` (категорія «завдання», пуш на «Сьогодні»).
  - Клієнт: кнопка «Штурхнути тих, хто ще не виконав» на картці ходу дня.
- **Спільна ціль 80%** була ще з P5: +3 бали кожному, хто виконав, у журналі балів; смуга й «Ціль досягнуто» на «Сьогодні».

## Тайний Санта (хвиля 2, v2.25)

- **Дані.** Налаштування — `Group.santa {drawAt, budget?, exchangeDate?, drawnAt?, tooFewAt?}`. Учасники — `groups/{g}/santa/{memberId}` (`SantaRepository`: `wishlist`, `joinedAt`, `receiverMemberId?`, `hints[]`). `assign()` в одній транзакції пише всі пари й `santa.drawnAt`, тому жеребкування відбувається лише раз.
- **API (`/groups/:id/santa`):**
  - `GET` — свій вигляд: налаштування, кількість учасників, мій вішлист, моє призначення з вішлистом отримувача й надісланими підказками, отримані підказки, після дати обміну — хто дарував мені. Організатор бачить імена учасників, але не пари.
  - `PUT` / `DELETE` — організатор вмикає, змінює або вимикає Санту; вимкнути можна лише до жеребкування.
  - `PUT /me {wishlist ≤500}` і `DELETE /me` — записатися або вийти, лише до жеребкування.
  - `POST /draw` — організатор проводить жеребкування зараз (422 `santa_too_few`, 409 `santa_drawn`).
  - `POST /hints {text ≤200}` — до 3 анонімних підказок отримувачу.
- **Жеребкування.** `drawCycle` будує одне коло з перемішаного списку: ніхто не дарує собі, від 3 учасників немає пар «навзаєм». Тік (`SANTA_RUNNER`, `listSantaDue`) проводить належні жеребкування. Якщо учасників менше 3, ставиться `tooFewAt` і організатору йде `santa_too_few`; нова дата знімає позначку.
- **Вихід і стирання.** Коли учасника вилучено або він стирає свої дані, коло зшивається (`withoutMember`): його дарувальник отримує його отримувача, підказки скидаються. Стирання групи видаляє `santa/`.
- **Скасування (v2.48, рішення власника 30.11).** Якщо після жеребкування вилучення лишає менше 3 учасників, Санту скасовано: `santa/` стерто, `group.santa` знято, тим, хто лишився, і організатору — `santa_cancelled` (службове, пуш і особистий Telegram) без імен і без `actorMemberId`; ключ за `drawnAt`, тож дві одночасні вилучення дають один запис. Перевірка йде після ремонту кола й рахує лише активних із отримувачем — тому й два одночасні вилучення не обходять поріг. Організатор, що грає, отримує один запис (як організатор). З дня обміну (`exchangeDate` за часом групи) Санту не скасовуємо: дарувальників уже розкрито (рішення власника 30.11). До жеребкування нічого не скасовується — тік і так ставить `tooFew`.
- **Сповіщення й події.** Нові види `santa_drawn`, `santa_hint` (категорія «завдання», пуш на сторінку «Я») і `santa_too_few` (службове, організатору). Подія `santa.changed`.
- **Клієнт.**
  - `features/santa/` — екран `/g/:id/santa`: підсумок, запис із вішлистом, «Ти даруєш…», підказки, розкриття.
  - Організатору — налаштування (дата й час жеребкування, бюджет, дата обміну), список учасників, «Провести жеребкування зараз» і «Вимкнути» з підтвердженням.
  - Вхід — кнопка «Тайний Санта» у «Я/Група»; перемикач «Тайний Санта в групі» при створенні вмикає Санту з жеребкуванням через 7 днів о 10:00.
- **Виправлено:** `RetentionModule` і `SantaModule` — `@Global`. Раніше тік у `GameModule` отримував `RETENTION_RUNNER = undefined` (через `@Optional`), тож автостирання не запускалось; тест тіку це фіксує.

## Telegram (P6b, v2.15)

- Сервер: `POST /auth/telegram {token, initData}` (підпис `initData` перевіряє сервер; 404 `telegram_unlinked` — ще не в групі); `telegram.initData` у `POST /join` і `/join/returning` прив'язує Telegram-акаунт до учасника; вебхук `POST /telegram/webhook` (секрет у заголовку) приймає `/connect <код>`; `POST /groups/:id/telegram/link-code`, `DELETE /groups/:id/telegram`. Бот пише в чат про відкриття дня й розкриття фото; те, що випало на тихі години 22–08, зберігається в `group.chatQueue {sendAt, texts}` (до 10) і йде о 08:00 за часом групи (`CHAT_QUEUE_RUNNER` у тіку, `GroupRepository.listChatDue`). `telegramUserId` стирають «Видалити мої дані», вилучення учасника й скидання PIN організатором. Один Telegram-акаунт на групу гарантує документ `groups/{g}/telegramIndex/{tgId}` (і при гонці); код `/connect` перевіряється й гаситься в одній транзакції (`consumeTelegramLink`); `/connect@ІншийБот` ігнорується (`TELEGRAM_BOT_USERNAME=CommandVibe_bot`). Непридатний або старший за 24 год `initData` у `/join` і `/join/returning` не блокує вхід — лише не прив'язує Telegram.
- Секрети Cloud Run: `telegram-bot-token`, `telegram-webhook-secret`; вебхук реєструє `tool/telegram_set_webhook.sh`.
- Клієнт: `core/platform/telegram_launch.dart` читає `tgWebAppData` і `tgWebAppStartParam` (токен запрошення) з фрагмента URL — без скрипта Telegram; `TelegramSignIn` пробує вхід до показу форми імені, будь-яка помилка лишає звичайну форму; `TelegramLinkCard` на екрані запрошення видає код `/connect …` організатору.
- Втрата чату (v2.21): `TelegramApi.sendMessage` повертає `ChatSendResult` (`sent | failed | gone | {migratedTo}`). Чат став супергрупою (`migrate_to_chat_id`) → `telegramChatId` замінюється на новий і повідомлення надсилається ще раз; 403 або `chat not found` → чат від'єднується (`telegramChatId` прибрано, `telegramLostAt` = час, черга скинута). Організатор бачить на всіх вкладках банер «Чат Telegram від'єднано» з кнопкою «Підключити знову» (код `/connect`); новий `/connect` або ручне від'єднання прибирає `telegramLostAt`.
- Клієнт (v2.21): `pageTelegramLaunch` читає запуск один раз і прибирає фрагмент з адреси (`history.replaceState`), щоб `initData` не потрапляв у скопійовані посилання. Mini App з меню бота без `startapp` і без сесії показує «Відкрий посилання з групи» з полем «Посилання або код запрошення» (`inviteTokenFromInput`: код, наше посилання або `t.me/…?startapp=`), без входу організатора. `409 telegram_taken` показує «Цей Telegram уже в групі під іншим ім'ям…», а не «ім'я зайняте».
- Не зроблено: відключення чату з застосунку, особисті повідомлення (хвиля 2).

## Видалення груп і акаунта (v2.16)

- Один шлях стирання — `RetentionService.purge(groupId)` (сервер, `src/retention/`): дані кожного учасника (фото, коментарі, лайки, скарги, сповіщення), пуш-токени, записи сесій (видаляються, не лише відкликаються), файли за префіксом `groups/<id>/` (хвилями по 32), учасники, дні, група; запис групи видаляється останнім, тож повтор після збою дочищає. Використовують три входи:
  1. `POST /groups/:id/deletion` (організатор) — `group.deletion {requestedAt, executeAt = +24 год}`, група працює до цього часу, учасники бачать `deletion` у `GET /groups/:id` і подію `group.deletion`; `DELETE /groups/:id/deletion` скасовує (409 `deletion_not_requested`, якщо нічого не просили).
  2. `DELETE /me/account` (організатор) — стирає всі його групи одразу, користувача Firebase, запис організатора, пуш-токени `o:<uid>` і сесії.
  3. Автовидалення: у `/internal/tick` (`RETENTION_RUNNER`) — групи з `retentionCheckAt <= now` (`listRetentionDue`, без перебору). `retentionCheckAt` ставлять: створення групи (чернетка), завершення гри (`game-engine`), кожен крок ретеншну (`nextRetentionCheck`: перше попередження → друге → стирання); старт гри скидає ретеншн чернетки. Відлік 30 днів — від кінця гри або, для чернетки без гри, від дня створення (той самий порядок попереджень і стирання). Перше попередження (7 днів) — о 10:00 локально за 7 днів до «30 днів після кінця гри» або на першому тіку пізніше; друге (1 день) — не раніше ніж через 6 днів після першого; стирання — пізніше з «30 днів після гри» і «7 днів після першого попередження», не раніше ніж через 12 год після другого і **ніколи без обох** (`eraseAt`, `lastWarningAt` у `retention.ts`). Попередження (`retention_warning`, `count` = днів): дзвіночок, пуш, Telegram-чат; позначка `Group.retention.reminded7|1` ставиться лише після запису в дзвіночок, тож невдале попередження повторюється й тримає стирання.
- Репозиторії: `GroupRepository.delete/listDeletionDue`, `MemberRepository.deleteAll`, `OrganizerRepository.delete`.
- Для всіх (v2.21): `GET /groups/:id` має `autoEraseAt` (після першого попередження; `announcedEraseAt`), сервер шле подію `group.retention`. `GroupLive.group` перечитує групу на `group.deletion|retention|deleted`; `GroupNotices` на кожній вкладці (`TabPage`) показує банер видалення (зі скасуванням для організатора) або «Фото й дані групи буде стерто …» (для чернетки — окремий текст); після `group.deleted` читання дає 404 → вихід на екран входу з будь-якої вкладки. Учасникам пушів про стирання немає.
- Клієнт: «Видалити групу» у вкладці групи, «Видалити акаунт» (діалог зі списком груп; якщо список не завантажився — діалог не відкривається, показується помилка) у вкладці групи й на списку груп; посилання політики й умов — на екрані приєднання, у вкладці «Я/Група» і на списку груп організатора: `/commandvibe/privacy|terms/` українською, `/en/commandvibe/…` іншими мовами (`AppConfig.privacyUri(language)`).
- Не зроблено: тексти попереджень у дзвіночку й чаті для чернетки ті самі, що для завершеної гри.
