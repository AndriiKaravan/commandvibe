# App Store Connect і Google Play — аркуш «скопіюй-встав»

**Стан 02.12:** власник заповнив App Store Connect за цим аркушем. Лишилось два кроки: ☐ Support URL (після публікації сторінки підтримки; тимчасово — privacy-сторінка) і ☐ прив'язати збірку +5 до версії.

Для власника. Усе нижче зведено з коду застосунку і сервера (стан `main`, збірка 1.0.0) та `docs/store/listing.md` + `docs/store/privacy-answers.md`. Публікує і натискає «Submit for Review» тільки власник.

Ідентифікатори: Bundle ID `com.karavanstudio.commandvibe` · Team `8RTTR2Y32B` · SKU — довільний (напр. `commandvibe-ios`).

---

## 1. App Information (ASC → App Information)

| Поле | Значення |
|---|---|
| Primary Language | Ukrainian (друга локалізація — English (U.S.)) |
| Category — Primary | Social Networking |
| Category — Secondary | Photo & Video |
| Content Rights | «Does not contain, show, or access third-party content» (весь вміст — від користувачів групи) |
| Price | Free (Pricing and Availability) |
| Availability | усі країни (рішення власника) |

## 2. Тексти сторінки версії

### Українська (Primary)
**Name (25/30):**
```
CommandVibe: фото-челендж
```
**Subtitle (25/30):**
```
Командна гра з фото щодня
```
**Promotional Text (145/170):**
```
Щодня нове фото-завдання для команди, друзів і сім'ї: бали, лайки, рейтинг наживо й фінал із колажем. Приєднуйтесь за посиланням, без реєстрації.
```
**Keywords (89/100):**
```
челендж,тімбілдинг,команда,фото,завдання,гра,офіс,корпоратив,адвент,новий рік,друзі,сім'я
```
**Description:**
```
CommandVibe — командний фото-челендж. Щодня відкривається одне завдання: «Сніговик біля дому», «Вид з мого робочого місця», «Щось жовте». Кожен знімає своє фото, а команда ставить лайки, коментує і змагається за місце в рейтингу.

Як це працює
• Організатор створює гру за хвилину: дата старту, кількість днів, теми завдань.
• Учасники приєднуються за посиланням, без реєстрації: ім'я — і в грі.
• Фото інших відкриваються, коли ти виконав завдання сам, — без спойлерів.
• Бали за виконання, швидкість, лайки і спільну ціль; рейтинг оновлюється наживо.

Режими гри
• Авто щодня, рулетка, режим зборів з великим екраном.
• Голосування за завдання, естафета, шанс відігратися, раптова клітинка з подвійними балами, парне завдання.
• Джокери за серії: пропуск, подвоєння, подарунок другу.

Фінал
• Топ-3, номінації і призи, які вписав організатор.
• Колаж і фінальне відео на 30–60 секунд — для командного чату чи LinkedIn.
• HR-звіт для організатора: лише загальні цифри, без стеження за людьми.

Для кого
• Команди й відділи — тімбілдинг без поїздки.
• Друзі й сім'ї — новорічний челендж на 1–4 тижні.
• Сезонні пакети завдань: Новий рік, весна, літо, тімбілдинг.

Приватність
• Фото бачить лише ваша група, після гри дані стираються через 30 днів.
• Метадані фото (геолокація, модель телефону) сервер видаляє.
• Аналітика — лише за вашою згодою. Без реклами.
```
**What's New in This Version:**
```
Перший випуск CommandVibe: щоденні фото-завдання, 8 режимів гри, джокери, рейтинг наживо, фінальне відео та HR-звіт.
```

### English (U.S.)
**Name (28/30):**
```
CommandVibe: Photo Challenge
```
**Subtitle (28/30):**
```
A daily photo game for teams
```
**Promotional Text (145/170):**
```
A new photo task every day for your team, friends and family: points, likes, a live ranking and a final with a collage. Join by link, no sign-up.
```
**Keywords (87/100):**
```
challenge,teambuilding,team,photo,daily task,game,office,advent,new year,friends,family
```
**Description:**
```
CommandVibe is a team photo challenge. Every day one task opens: "A snowman by your home", "The view from my desk", "Something yellow". Everyone takes their own photo, and the team likes, comments and races for a place in the rating.

How it works
• The organizer sets up a game in a minute: start date, number of days, task themes.
• Players join with a link, no sign-up: a name, and you're in.
• Other people's photos open once you've done the task yourself — no spoilers.
• Points for doing it, for speed, for likes and for the shared goal; the rating updates live.

Game modes
• Automatic daily, roulette, meeting mode with a big screen.
• Vote for the task, relay, comeback, surprise door with double points, pair task.
• Jokers for streaks: skip a day, double a day, give one to a friend.

The final
• Top three, nominations and the prizes the organizer named.
• A collage and a 30–60 second final video for your team chat or LinkedIn.
• An HR report for the organizer: group numbers only, nobody is tracked.

Who it's for
• Teams and departments — teambuilding without a trip.
• Friends and families — a New Year challenge of 1–4 weeks.
• Seasonal task packs: New Year, spring, summer, teambuilding.

Privacy
• Only your group sees the photos; the game's data is erased 30 days after it ends.
• The server removes photo metadata such as location and phone model.
• Analytics only with your consent. No ads.
```
**What's New in This Version:**
```
The first release of CommandVibe: daily photo tasks, 8 game modes, jokers, a live rating, the final video and the HR report.
```

## 3. URL-адреси

| Поле | Ukrainian | English |
|---|---|---|
| Privacy Policy URL | `https://karavanstudio.dev/commandvibe/privacy/` | `https://karavanstudio.dev/en/commandvibe/privacy/` |
| Terms (у описі/Review notes, окремого поля нема) | `https://karavanstudio.dev/commandvibe/terms/` | `https://karavanstudio.dev/en/commandvibe/terms/` |
| Marketing URL (необов'язково) | `https://commandvibe.karavanstudio.dev` | те саме |
| **Support URL (обов'язково)** | ⚠ сторінки підтримки ще немає (`/commandvibe/support/` дає 404). Тимчасово вказати `https://karavanstudio.dev/commandvibe/privacy/` (там є support@karavanstudio.dev); краще додати сторінку в проєкті sitelanding. | `https://karavanstudio.dev/en/commandvibe/privacy/` |

Support email: `support@karavanstudio.dev`.

## 4. Скриншоти → слоти

Файли: `commandvibe-releases/store-assets/` (знято 03.12 зі збірки +9: «Стрічка» з підписами під фото, сторінка фото, «Календар» нового вигляду, «Рейтинг»; попередні — у `old-2026-12-02/`, ще старіші з вкладкою «Сьогодні» — у `old-2026-11-30/`). Порядок показу: feed → photo → days → rating.

| Слот ASC | Яку папку брати | Розмір | Файли (UA / EN) |
|---|---|---|---|
| iPhone 6.9" Display | `app-store/iphone-6.9/` | 1320×2868 | `uk-iphone-6.9-{feed,photo,days,rating}.png` / `en-…` |
| iPad 13" Display | `app-store/ipad-13/` | 2064×2752 | `uk-ipad-13-…` / `en-ipad-13-…` |
| iPhone 6.1"/6.3"/6.5"/5.5", iPad менших розмірів | — не завантажувати | | ASC масштабує з 6.9" і 13"; наші 1206×2622 слот 6.3" відхиляв — вони не потрібні |

UA-скриншоти — в Ukrainian-локалізацію, EN — в English.

## 5. App Privacy (ASC → App Privacy)

Відповідь на «Do you or your third-party partners collect data from this app?» — **Yes**. «Used for tracking» — **No** для всіх типів (немає реклами, ATT не потрібен).

| Категорія / тип даних ASC | Збираємо? | Прив'язано до особи? | Для чого | Звідки |
|---|---|---|---|---|
| Contact Info → Email Address | так (лише організатор) | **так** | App Functionality | вхід Google/Apple організатора |
| Contact Info → Name | так | **так** | App Functionality | ім'я або нікнейм у групі |
| User Content → Photos or Videos | так | **так** | App Functionality | фото завдань, аватар, фінальне відео; метадані EXIF сервер видаляє |
| User Content → Other User Content | так | **так** | App Functionality | коментарі, скарги, побажання Санти |
| Identifiers → User ID | так | **так** | App Functionality | uid Firebase; Google/Apple/Telegram id — за бажанням |
| Identifiers → Device ID | так | **так** | App Functionality | токен push (FCM/APNs) |
| Usage Data → Product Interaction | так, **лише за згодою** | ні | Analytics | GA4, без ідентифікаторів людей і груп |
| Diagnostics → Crash Data | так | ні | App Functionality | Crashlytics |
| Location, Contacts, Health, Financial, Browsing/Search History, Purchases, Sensitive Info | **ні** | | | геодані з EXIF видаляються |

Після відповідей ASC покаже підсумкову «підсумкову картку: *Data Linked to You* (Contact Info, User Content, Identifiers), *Data Not Linked to You* (Usage Data, Diagnostics).

## 6. Age Rating (анкета ASC, нова форма з 7 кроків; заповнено власником 03.12)

| Крок | Питання | Відповідь |
|---|---|---|
| 1 Features | Parental Controls / Age Assurance | No / No |
| 1 Capabilities | Unrestricted Web Access | No |
| 1 | **User-Generated Content** | **Yes** — фото, підписи, коментарі; скарга, приховування фото організатором, вилучення учасника, доступ лише за запрошенням |
| 1 | **Social Media** | **Yes** (рішення власника 03.12: є стрічка фото групи з лайками й коментарями); вимагає UGC = Yes |
| 1 | Social Media Disabled for Users Under 13 | No (Declared Age Range API не використовуємо) |
| 1 | **Messaging and Chat** | **Yes** — коментарі під фото |
| 1 | Shared Location / Advertising | No / No (EXIF з геоданими видаляється) |
| 2 Mature Themes | Profanity, Horror, Alcohol/Tobacco/Drugs | None (тест каталогу забороняє згадки алкоголю) |
| 2 | Dating and Relationships | No |
| 3 Medical | Medical or Treatment Information / Health or Wellness Topics | None / No |
| 4 Sexuality | Mature or Suggestive, Sexual Content or Nudity, Graphic | None (п. 7 Умов забороняє) |
| 5 Violence | Cartoon, Realistic, Prolonged, Guns or Weapons | None |
| 6 Chance | Simulated Gambling | None («рулетка» лише обирає завдання чи учасника) |
| 6 | **Contests** | **Frequent** — уся гра: бали, рейтинг, фінал, призи |
| 6 | Gambling / Loot Boxes | No / No |
| 7 | Age Categories and Override | Not Applicable; Age Suitability URL — порожньо |

**Підсумок Apple: 16+** (UGC + коментарі). Через місцеві закони Apple не продає застосунок в Афганістані й Марокко. Вручну рейтинг не підвищувати.

## 7. App Review Information

| Поле | Значення |
|---|---|
| Contact | власник (ім'я, телефон, `support@karavanstudio.dev`) |
| Sign-In required | **No** (гравець входить за посиланням без реєстрації) |
| Demo account | не потрібен — див. нотатки |

**Із збірки 1.0.0 (10)** діють нотатки й поля Sign-In Information з `docs/store/app-review-2-1.md` (розділ Б): у них блокування, скарга на коментар і демо-організатор. Нижче — нотатки збірки 9, для історії.

**Notes (English), вставити як є:**
```
CommandVibe is a daily photo game for teams, friends and families. No account is required to play.

HOW TO REVIEW AS A PLAYER (no sign-in):
1. Open this invite link on the device: https://commandvibe.karavanstudio.dev/j/MqFC0Ob-IfVolFF_xBIttQ
   (or tap "I have an invite link" on the first screen and paste it). It opens the test group "Review".
2. Enter any name, accept the rules, tap "Join the game". Skip the PIN step with "Later".
3. The app opens on "Feed". Tap the task line at the top (it opens "Calendar"), tap the camera button and take a photo or choose one from the gallery. After your photo is in, other people's photos open in "Feed"; you can like, comment, report.

RETURNING PLAYER: on the first screen "I'm already playing" signs in with a Google or Apple account the player linked earlier and lists their groups.

HOW TO REVIEW AS AN ORGANIZER:
On the first screen tap "I'm the organizer" and sign in with "Sign in with Apple" (Google is also offered). Then create a group or open the panel of an existing one. A new account without groups lands on "New group"; "Back" and "Sign out" are at the bottom. Data deletion: tab "Me" -> "Delete my data" (players); the organizer list "My groups" (bottom) and the tab "Me" of the owner -> "Delete account".

Notes: photos are visible only to members of the group; EXIF/location metadata is stripped on the server; there is no advertising and no tracking; analytics are off until the user agrees in the in-app banner. Push notifications (APNs) are optional. Reporting/moderation: any photo can be reported; the organizer can hide a photo or remove a member.
Privacy policy: https://karavanstudio.dev/en/commandvibe/privacy/
```

## 8. Інші поля при поданні

| Поле | Відповідь |
|---|---|
| Export Compliance (при завантаженні збірки / в ASC) | «Uses encryption: Yes — тільки стандартне (HTTPS/TLS), exempt». У `Info.plist` стоїть `ITSAppUsesNonExemptEncryption = NO` (збірка +5), тож питання зникне |
| Advertising Identifier (IDFA) | **No** (на iOS не використовуємо; AD_ID на Android з 1.0.1 лише після згоди — App Store не стосується) |
| Content Rights | див. п. 1 |
| Version Release | на вибір власника: «Manually release» (рекомендовано для першого релізу) |
| Sign in with Apple | є для організатора; нічого додатково не заповнювати |
| App Compliance → AI Generated or Synthetic Content (China mainland) | **No**. У застосунку й на сервері немає ШІ: фото лише зменшуються, розмиваються й очищуються від EXIF (`sharp`), фінальне відео складається з самих фото групи, тексти завдань — готовий каталог (перевірено в коді 03.12) |
| App Compliance → Security Assessment (China mainland) | **No** (порада хаба). Застосунок — закриті групи за запрошенням: стрічка фото, коментарі й лайки бачать лише учасники своєї групи; публічних стрічок, форумів чи відкритих коментарів немає; наскрізно зашифрованого месенджера немає |

## 9. Перевірки на iPhone (робить власник, пакетом на збірці +5)

TestFlight → збірка 1.0.0 (останній номер):
1. **Запуск і екран запуску:** світла і темна тема системи — однотонний фон і марка «Скло» по центру, без білого миготіння.
2. **Universal Links:** у Нотатках/Повідомленнях тапнути `https://commandvibe.karavanstudio.dev/j/MqFC0Ob-IfVolFF_xBIttQ` → відкривається застосунок на «Вас запросили в «Review»» (не Safari). Те саме, коли застосунок уже відкритий (теплий старт).
3. **Гравець:** імʼя → згода → «Виконати» → камера/бібліотека → «Виконано ✓»; лайк чужого фото, коментар, «Поскаржитись».
4. **Sign in with Apple (організатор):** «Я організатор» → Apple → список груп; вихід і повторний вхід.
5. **Вхід Google (організатор):** працює (перевірено власником).
6. **Push:** дозволити сповіщення (вкладка «Я») → від іншого гравця отримати коментар/лайк/«Штурхнути» → пуш приходить, тап відкриває потрібний екран; Telegram-нагадування — кнопка в «Я» відкриває бота.
7. **App Attest / App Check:** без помилок «Немає зв'язку» при вході та фото (сервер у режимі monitor).
8. **Видалення даних:** «Я» → «Видалити мої дані» (на тестовій групі) — підтвердження працює.

---

## 10. Google Play — скриншоти (Store listing)

Файли: `commandvibe-releases/store-assets/google-play/`. Мінімум 2 для телефона; для планшетів — якщо хочете показ на планшетах.

| Розділ Play | Папка | Розмір | Файли |
|---|---|---|---|
| Phone screenshots | `play-phone/` | 1080×1920 | `uk-play-phone-{feed,photo,days,rating}.png` (UA), `en-…` (EN) |
| 7-inch tablet screenshots | `play-tablet-7/` | 1200×1920 | `…-play-tablet-7-…` |
| 10-inch tablet screenshots | `play-tablet-10/` | 1600×2560 | `…-play-tablet-10-…` |
| App icon | `icon-512.png` | 512×512 | з `docs/store/play/` |
| Feature graphic | `feature-graphic-1024x500.png` (UA), `…-en.png` (EN) | 1024×500 | з `docs/store/play/` |

Короткий опис Play: UA — «Щоденні завдання з фото для команди, друзів і сім'ї: бали, рейтинг і фінал.» (75/80); EN — «Daily photo tasks for your team, friends and family: points, rating and a final.» (80/80). Повний опис — той самий, що в розділі 2.
