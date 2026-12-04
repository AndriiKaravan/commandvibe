# App Store: відповідь на Guideline 2.1 — Information Needed (1.0.0 (9) → 1.0.0 (10))

Для власника. Apple повернула 1.0.0 (9) із запитом інформації. Відповідь надсилає власник в App Store Connect → **Resolution Center** (текст А). Текст Б іде в **App Review Information → Notes** версії 1.0.0 для збірки 10 (замінити старі нотатки з `app-store-connect.md`, п. 7). Запис екрана робить власник за сценарієм В.

Демо-акаунта немає: у **Sign-In Information** вимкнено «Sign-in required». Гравець входить без акаунта за загальним посиланням групи «Review», організатор — своїм Apple або Google і створює власну групу.

## Що змінилось у збірці 10 (для Guideline 1.2)

- **Заблокувати користувача.** Під чужим фото кнопка «Заблокувати автора», у меню ⋮ чужого коментаря — «Заблокувати автора». Після підтвердження фото й коментарі цього учасника зникають для того, хто заблокував. Організатор отримує скаргу автоматично. Розблокувати можна у вкладці «Я» → «Заблоковані».
- **Поскаржитися на коментар.** Меню ⋮ чужого коментаря → «Поскаржитись» → причина. Скарга потрапляє у «Звіти та модерація» → «Скарги» організатора поруч зі скаргами на фото. Організатор видаляє коментар або відхиляє скаргу. Заблокованого учасника він може вилучити з гри.
- **Видалення акаунта організатора** спершу відкликає вхід через Apple (ключ уже налаштовано у Firebase, див. `docs/ops.md`).

## А. Resolution Center (English, вставити як є)

```
Hello App Review team,

Thank you for the review. Build 1.0.0 (10) answers your questions and adds blocking and comment reporting. A screen recording from a physical iPhone is attached.

1. Screen recording
The attached video was recorded on an iPhone running the latest iOS and starts at app launch. It shows: an organizer signing in with Sign in with Apple and creating a group; a player joining by invite link (no account needed); the daily photo task, a like and a comment; reporting a photo and a comment; blocking a user; the organizer's moderation queue; deleting a player's data and deleting the organizer's account. There is no paid content and there are no in-app purchases.

2. Purpose and audience
CommandVibe is a daily photo game for closed groups: work teams, HR and office managers who run team building, and friends or families. Every day the group gets one photo task (for example "The view from my desk"). Members post a photo, like and comment on each other's photos and see a shared ranking; the game ends with a collage and a short video of the group's photos. It replaces a trip or an event: a team plays for 1–4 weeks from their own phones.

3. How to access the app
- Player (no sign-in): open the invite link https://commandvibe.karavanstudio.dev/j/MqFC0Ob-IfVolFF_xBIttQ on the device, or tap "I have an invite link" on the first screen and paste it. It opens the test group "Review", which already has photos, likes and comments from other members. Enter any name, accept the rules, tap "Join the game", skip the PIN with "Later".
- Organizer: on the first screen tap "I'm the organizer", sign in with Apple or Google (any account) and create your own group. Its panel shows members, settings, reports and moderation.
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
- Any photo or comment can be reported from the photo screen; reports go to the group's organizer at once (push notification and the "Reports" queue).
- Any member can block another member; the blocked member's photos and comments disappear for them and the organizer is told.
- The organizer can hide a photo, delete any comment and remove a member; we answer reports sent to support@karavanstudio.dev within 24 hours.

Account deletion
- Player: tab "Me" -> "Delete my data" erases their photos, comments and likes and leaves the group.
- Organizer: tab "Me" -> "Delete account" erases the account and all groups it owns at once.

Thank you,
Karavan Studio
```

## Б. App Review Information → Notes (English, для збірки 10)

**Sign-In Information:** «Sign-in required» вимкнено, полів логіна й пароля немає. Notes (≈3000 знаків з 4000):

```
CommandVibe is a daily photo game for closed groups: work teams, HR and office managers who run team building, friends and families. Every day the group gets one photo task; members post a photo, like and comment on each other's photos and see a shared ranking. The game ends with a collage and a short video of the group's photos.

HOW TO REVIEW
Player (no account): open https://commandvibe.karavanstudio.dev/j/MqFC0Ob-IfVolFF_xBIttQ on the device, or tap "I have an invite link" on the first screen and paste it. Type any display name, accept the rules, tap "Join the game", skip the PIN with "Later". The app opens on "Feed": tap the task line at the top, then the camera button, and take or choose a photo.
Organizer: on the first screen tap "I'm the organizer", sign in with Apple or Google (any account) and create your own group. The group panel shows members, settings and "Reports and moderation".

USER-GENERATED CONTENT (Guideline 1.2)
- Report a photo: open a photo -> "Report" under it -> choose a reason.
- Report a comment: the ⋮ menu of someone else's comment -> "Report".
- Block a user: "Block the author" under someone else's photo, or the ⋮ menu of their comment -> "Block the author". Their photos and comments disappear for you at once, and the organizer is told automatically. Unblock: tab "Me" -> "Blocked members".
- Organizer: group panel -> "Reports and moderation" lists reported photos, reported comments and blocked members; hide a photo, delete a comment, remove a member, or dismiss.
- Every member accepts the rules (no objectionable content) before joining. Groups are closed: only people with the invite link see their photos and comments.

ACCOUNT DELETION
- Player: tab "Me" -> "Delete my data" erases their photos, comments and likes and leaves the group.
- Organizer: tab "Me" -> "Delete account" erases the account and every group it owns at once; with Sign in with Apple it also revokes the Apple sign-in.

EXTERNAL SERVICES
Google Firebase: Authentication (Sign in with Apple and Google, organizers only), Cloud Firestore (game data), Cloud Messaging with APNs (optional push notifications), Crashlytics (crash reports), Analytics (only after consent in the in-app banner), App Check with App Attest. Google Cloud: Cloud Run (our API server) and Cloud Storage (photos; the server strips EXIF and location data). Telegram (optional): a player may connect a bot for reminders. No advertising, no tracking, no third-party AI.

REGIONS
The app works the same in every country and region where it is offered; content and features do not change by region. It is localized in Ukrainian and English.

REGULATED INDUSTRIES
CommandVibe is not in a regulated industry and needs no licenses or documents. Points and prizes are named by the group's organizer; they are not money and nothing is sold in the app. No in-app purchases, no paid content.

Terms: https://karavanstudio.dev/en/commandvibe/terms/ · Privacy: https://karavanstudio.dev/en/commandvibe/privacy/ · Support: support@karavanstudio.dev
```

## В. Сценарій запису екрана (власник, iPhone, остання iOS)

Підготовка: збірка 1.0.0 (10) з TestFlight. Перед записом видалити застосунок, щоб запис почався зі встановленого «з нуля». Потрібен другий пристрій або вебверсія (`commandvibe.karavanstudio.dev`) для другого гравця. Без кроку 1 запис вийде неповним — він потрібен, щоб на iPhone були чужі фото й коментарі.

1. **Другий пристрій (не в записі):** відкрити посилання групи «Review», увійти як «Taras», виконати завдання дня з фото і залишити коментар під будь-яким фото.
2. Центр керування → **Запис екрана** → старт. Запустити CommandVibe з головного екрана: показати перший екран.
3. **Організатор:** «Я організатор» → **Sign in with Apple** → список груп → «Нова група» → назва, старт сьогодні, 7 днів → «Створити». Показати посилання запрошення (QR/«Поділитися»). Вийти: «Я» → «Вийти».
4. **Гравець:** «У мене є посилання» → вставити посилання групи «Review» → ім'я «Reviewer» → згода з правилами → «Приєднатися» → «Пізніше» на PIN.
5. **Завдання дня:** рядок завдання вгорі → кнопка камери → зробити фото → «Готово». Відкрилась «Стрічка» з чужими фото.
6. **Соціальне:** лайк під фото «Taras» → коментар «Nice!» → «Надіслати».
7. **Скарга на фото:** на фото «Taras» → «Поскаржитись» → «Недоречне фото» → «Скаргу надіслано».
8. **Скарга на коментар:** під фото — коментар «Taras» → ⋮ → «Поскаржитись» → «Образливий або недоречний».
9. **Блокування:** ⋮ коментаря «Taras» → «Заблокувати автора» → «Заблокувати». Показати, що фото й коментарі «Taras» зникли зі «Стрічки». Вкладка «Я» → «Заблоковані» → «Taras» є в списку (розблоковувати не обов'язково).
10. **Модерація (організатор):** «Я» → «Вийти» → «Я організатор» → Apple → групу, де в кроці 1 «Taras» лишив коментар і де ви організатор (власна тестова група власника) → панель → вкладка «Звіти та модерація» → «Скарги (N)». Показати три розділи: фото, коментарі, заблоковані учасники. На коментарі — «Видалити», на учасникові — «Відхилити скаргу».
11. **Видалення даних гравця:** увійти гравцем у групу «Review» → «Я» → «Видалити мої дані» → підтвердити. Показати, що гравець вийшов з групи.
12. **Видалення акаунта організатора:** увійти організатором (тестовим Apple ID) → «Я» → «Видалити акаунт» → ввести «DELETE» → підтвердити → Apple просить підтвердити вхід → підтвердити. Показати перший екран застосунку. Поза записом перевірити: Налаштування → Apple ID → «Вхід через Apple» — CommandVibe зник.
13. Зупинити запис. Файл (.mov) прикріпити в Resolution Center до тексту А.

Платного контенту немає — у записі сказати це не потрібно, текст А це пояснює.

## Демо-дані

- Група «Review» (загальне посилання `…/j/MqFC0Ob-IfVolFF_xBIttQ`) лишається для рецензентів; у ній уже є фото, лайки й коментарі. Її не змінювати до кінця рев'ю (14.12).
- Демо-акаунта організатора немає: рецензент входить своїм Apple або Google і створює групу сам.
- У Notes — лише **загальне** посилання групи. Особисте запрошення закривається після першого входу (`410 invite_closed`): так 04.12 зламалося посилання `DeznMp…`.
- Перед поданням: `curl https://commandvibe-api-889388170734.europe-central2.run.app/join/MqFC0Ob-IfVolFF_xBIttQ` → `{"groupName":"Review",…}`, не 410.
