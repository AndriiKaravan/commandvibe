# App Store: відповідь на Guideline 2.1 — Information Needed (1.0.0 (9) → 1.0.0 (12))

Для власника. Apple повернула 1.0.0 (9) із запитом інформації. Відповідь надсилає власник в App Store Connect → **Resolution Center** (текст А). Текст Б іде в **App Review Information → Notes** версії 1.0.0 для збірки 12 (замінити старі нотатки з `app-store-connect.md`, п. 7). Запис екрана робить власник за сценарієм В.

**Стан (04.12):** 1.0.0 (12) подано в App Store без відео й без тексту А. Якщо Apple знову поверне з Guideline 2.1 — відповісти в Resolution Center текстом А, додати запис за сценарієм В і замінити Notes текстом Б.

Демо-акаунта немає: у **Sign-In Information** вимкнено «Sign-in required». Гравець входить без акаунта за загальним посиланням групи «Review», організатор — своїм Apple або Google і створює власну групу.

## Що змінилось у збірках 10–12 (для Guideline 1.2)

- **Заблокувати користувача.** Під чужим фото кнопка «Заблокувати автора», у меню ⋮ чужого коментаря — «Заблокувати автора». Після підтвердження фото й коментарі цього учасника зникають для того, хто заблокував. Організатор отримує скаргу автоматично. Розблокувати можна у вкладці «Я» → «Заблоковані».
- **Поскаржитися на коментар.** Меню ⋮ чужого коментаря → «Поскаржитись» → причина. Скарга потрапляє у «Скарги та модерація» організатора поруч зі скаргами на фото. Організатор видаляє коментар або відхиляє скаргу. Заблокованого учасника він може вилучити з гри.
- **Видалення акаунта організатора** спершу відкликає вхід через Apple (ключ уже налаштовано у Firebase, див. `docs/ops.md`).
- **Збірка 11:** «Назад» з екрана скарг, відкритого з дзвіночка чи пушу, більше не веде на порожній екран (знайдено власником на збірці 10).
- **Збірка 12:** на Android знову працює аналітика (лише за згодою): без ресурсу `google_app_id` нативний Firebase Analytics відкидав усі події. На iOS змін немає.

## А. Resolution Center (English, вставити як є)

```
Hello App Review team,

Thank you for the review. Build 1.0.0 (12) answers your questions and adds blocking and comment reporting. A screen recording from a physical iPhone is attached.

1. Screen recording
The attached video was recorded on a physical iPhone running the latest iOS and starts at app launch. It shows: an organizer signing in with Google and creating a group; a second member joining from the web version and posting a photo and a comment; a player joining the group on the iPhone by invite link (no account needed); the daily photo task, a like and a comment; reporting a photo and a comment; blocking a user and the "Blocked members" list; the organizer's "Complaints and moderation" queue with the reported photo, comment and blocked member, and deleting the reported comment; a player deleting their data; the organizer deleting their account. There is no paid content and there are no in-app purchases.

2. Purpose and audience
CommandVibe is a daily photo game for closed groups: work teams, HR and office managers who run team building, and friends or families. Every day the group gets one photo task (for example "The view from my desk"). Members post a photo, like and comment on each other's photos and see a shared ranking; the game ends with a collage and a short video of the group's photos. It replaces a trip or an event: a team plays for 1–4 weeks from their own phones.

3. How to access the app
- Player (no sign-in): open the invite link https://commandvibe.karavanstudio.dev/j/MqFC0Ob-IfVolFF_xBIttQ on the device, or tap "I have an invite link" on the first screen and paste it. It opens the test group "Review", which already has photos, likes and comments from other members. Enter any name, accept the rules, tap "Join the game", skip the PIN with "Later".
- Organizer: on the first screen tap "I'm the organizer", sign in with Apple or Google (any account), create a group and set up the game ("Build the calendar"). The group panel shows members, settings and "Complaints and moderation".
All features are available without payment.

4. External services
- Google Firebase: Authentication (Sign in with Apple and Google for organizers), Cloud Firestore (game data), Cloud Messaging with APNs (optional push notifications), Crashlytics (crash reports), Analytics (only after the user agrees in the in-app banner), App Check with App Attest.
- Google Cloud: Cloud Run (our API server) and Cloud Storage (photos; the server strips EXIF and location metadata).
- Telegram (optional): a player may connect a Telegram bot for reminders; the app works fully without it.
There is no advertising, no tracking and no third-party AI service.

5. Regional differences
The app works the same in every country and region where it is offered. Content and features do not change by region. The app is localized in Ukrainian and English.

6. Regulated industries
CommandVibe does not operate in a regulated industry (no health, finance, gambling, education credentials or similar) and needs no licenses or documents. The game's points and prizes are named by the group's organizer and are not money or anything sold in the app.

User-generated content safeguards (Guideline 1.2)
- Groups are closed: only people with the group's invite link can see its photos and comments.
- Every member accepts the rules (no objectionable content, Terms of Use: https://karavanstudio.dev/en/commandvibe/terms/) before joining.
- Any photo or comment can be reported; reports go to the group's organizer at once (push notification and the "Complaints and moderation" queue).
- Any member can block another member; the blocked member's photos and comments disappear for them and the organizer is told.
- The organizer can hide a photo, delete any comment and remove a member; we answer reports sent to support@karavanstudio.dev within 24 hours.

Account deletion
- Player: tab "Me" -> "Delete my data" erases their photos, comments and likes and leaves the group.
- Organizer: "My groups" -> "Delete account" erases the account and every group it owns at once; with Sign in with Apple it also revokes the Apple sign-in.

Thank you,
Karavan Studio
```

## Б. App Review Information → Notes (English, для збірки 12)

**Sign-In Information:** «Sign-in required» вимкнено, полів логіна й пароля немає. Notes (3089 знаків з 4000):

```
CommandVibe is a daily photo game for closed groups: work teams, HR and office managers who run team building, friends and families. Every day the group gets one photo task; members post a photo, like and comment on each other's photos and see a shared ranking. The game ends with a collage and a short video of the group's photos.

HOW TO REVIEW
Player (no account): open https://commandvibe.karavanstudio.dev/j/MqFC0Ob-IfVolFF_xBIttQ on the device, or tap "I have an invite link" on the first screen and paste it. Type any display name, accept the rules, tap "Join the game", skip the PIN with "Later". The app opens on "Feed": tap the task line at the top, then the camera button, and take or choose a photo.
Organizer: on the first screen tap "I'm the organizer", sign in with Apple or Google (any account), create your own group and tap "Build the calendar" in its game settings. The group panel shows members, settings and "Complaints and moderation".

USER-GENERATED CONTENT (Guideline 1.2)
- Report a photo: open a photo -> "Report" under it -> choose a reason.
- Report a comment: the ⋮ menu of someone else's comment -> "Report".
- Block a user: "Block the author" under someone else's photo, or the ⋮ menu of their comment -> "Block the author". Their photos and comments disappear for you at once, and the organizer is told automatically. Unblock: tab "Me" -> "Blocked members".
- Organizer: group panel -> "Complaints and moderation" lists reported photos, reported comments and blocked members; hide a photo, delete a comment, remove a member, or dismiss.
- Every member accepts the rules (no objectionable content) before joining. Groups are closed: only people with the invite link see their photos and comments.

ACCOUNT DELETION
- Player: tab "Me" -> "Delete my data" erases their photos, comments and likes and leaves the group.
- Organizer: "My groups" -> "Delete account" erases the account and every group it owns at once; with Sign in with Apple it also revokes the Apple sign-in.

EXTERNAL SERVICES
Google Firebase: Authentication (Sign in with Apple and Google, organizers only), Cloud Firestore (game data), Cloud Messaging with APNs (optional push notifications), Crashlytics (crash reports), Analytics (only after consent in the in-app banner), App Check with App Attest. Google Cloud: Cloud Run (our API server) and Cloud Storage (photos; the server strips EXIF and location data). Telegram (optional): a player may connect a bot for reminders. No advertising, no tracking, no third-party AI.

REGIONS
The app works the same in every country and region where it is offered; content and features do not change by region. It is localized in Ukrainian and English.

REGULATED INDUSTRIES
CommandVibe is not in a regulated industry and needs no licenses or documents. Points and prizes are named by the group's organizer; they are not money and nothing is sold in the app. No in-app purchases, no paid content.

Terms: https://karavanstudio.dev/en/commandvibe/terms/ · Privacy: https://karavanstudio.dev/en/commandvibe/privacy/ · Support: support@karavanstudio.dev
```

## В. Сценарій запису екрана (власник, iPhone, остання iOS)

Організатор входить через Google тестовим акаунтом, який не шкода видалити. Група «Review» і власний Apple ID власника в записі не беруть участі. Порядок важливий: «Видалити мої дані» стирає всі скарги й блокування цього гравця, тому модерацію показуємо **до** видалення даних, а видалення — на окремому гравці («Reviewer 2»). Гравець без PIN після виходу повернутися не може.

0. **Поза записом:** видалити застосунок, поставити збірку 1.0.0 (12) з TestFlight. Бажано перемкнути iPhone на англійську, щоб підписи збігалися з текстом А (слово підтвердження тоді `DELETE`, українською — `ВИДАЛИТИ`).
1. **Запис, організатор:** запуск → «Я організатор» → Google → «Нова група» «Demo» («Підтверджувати нових учасників» вимкнено) → «Створити» → «Налаштування гри»: перший день сьогодні, час відкриття 09:00 (раніше за поточний) → «Скласти календар». Без календаря група лишається чернеткою і фото викласти не можна. → «Поділитися посиланням», переслати його на Mac.
2. **Mac, веб (`commandvibe.karavanstudio.dev`):** «Taras» входить у Demo за посиланням, викладає фото дня і пише коментар під своїм фото.
3. **iPhone, гравець:** «Мої групи» → «Вийти з акаунта» → «У мене є посилання» → вставити посилання Demo → «Reviewer» → правила → «Приєднатися» → «Пізніше» на PIN → завдання дня з фото → лайк і коментар під фото «Taras».
4. **Скарги й блокування:** на фото «Taras» → «Поскаржитись» → причина; ⋮ коментаря «Taras» → «Поскаржитись»; ⋮ → «Заблокувати автора» → фото й коментарі «Taras» зникли → «Я» → «Заблоковані». «Видалити мої дані» тут **не** натискати.
5. **Модерація:** «Я» → «Вийти» → підтвердити → «Я організатор» → Google → Demo → «Скарги та модерація»: фото, коментар, заблокований учасник → на коментарі «Видалити».
6. **Видалення даних гравця:** «Мої групи» → «Вийти з акаунта» → «У мене є посилання» → посилання Demo → «Reviewer 2» → «Пізніше» → «Я» → «Видалити мої дані» → підтвердити.
7. **Видалення акаунта організатора:** «Я організатор» → Google → «Мої групи» → «Видалити акаунт» → ввести слово підтвердження → підтвердити → перший екран. Зупинити запис; файл (.mov) прикріпити в Resolution Center до тексту А.

Платного контенту немає — у записі сказати це не потрібно, текст А це пояснює.

## Демо-дані

- Група «Review» (загальне посилання `…/j/MqFC0Ob-IfVolFF_xBIttQ`) лишається для рецензентів; у ній уже є фото, лайки й коментарі. Її не змінювати до кінця рев'ю (14.12).
- Демо-акаунта організатора немає: рецензент входить своїм Apple або Google і створює групу сам.
- У Notes — лише **загальне** посилання групи. Особисте запрошення закривається після першого входу (`410 invite_closed`): так 04.12 зламалося посилання `DeznMp…`.
- Перед поданням: `curl https://commandvibe-api-889388170734.europe-central2.run.app/join/MqFC0Ob-IfVolFF_xBIttQ` → `{"groupName":"Review",…}`, не 410.
