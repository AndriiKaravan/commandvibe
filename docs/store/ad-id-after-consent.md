# 1.0.1: рекламний ідентифікатор Android після згоди — тексти й Play Console

Для власника (через хаб). Код — гілка `feat/ad-id-after-consent`. Тексти нижче — чернетки на погодження; без погодженого банера гілку не зливати: згода має чесно казати, на що людина погоджується.

## Що змінилось у застосунку (лише Android)

- До згоди — як зараз: аналітика вимкнена, рекламний ідентифікатор (AD_ID) не читається; у маніфесті всі рекламні сигнали стартують «заборонено» (`google_analytics_default_allow_ad_storage`, `…_ad_user_data`, `…_ad_personalization_signals` = false).
- Після «Допомогти» (банер або перемикач у «Я»): аналітика вмикається, а також `ad_storage` і `ad_user_data` — Google Analytics бачить AD_ID. Щоб Google Ads вчилась на організаторах, GA4 має бути пов'язаний із Google Ads, а `group_created` позначено ключовою подією (key event) — це налаштування в консолях, робить власник. Аудиторій для ремаркетингу не буде: персоналізацію вимкнено. Персоналізація реклами (`ad_personalization`, ремаркетинг) лишається вимкненою.
- «Ні, дякую» або вимкнений перемикач — усе знову вимкнено, властивість `role` в GA4 очищається.
- Установки, які так і не погодились, у GA4 не потрапляють зовсім (і `first_open` теж) — це ціна згоди наперед.
- Роль у GA4: властивість користувача `role` = `organizer` (разом із `group_created`) або `participant` (разом із `join_group`); організатор лишається `organizer`, навіть якщо потім вступить у чужу групу. Без імен і ідентифікаторів груп. Якщо подія сталася до згоди, роль зберігається лише на пристрої й надсилається, щойно людина погодиться.
- iOS і веб: без змін (IDFA не читаємо, ATT не потрібен, рекламні сигнали не вмикаються). Роль `role` — на всіх платформах після згоди.

## Банер згоди (чернетка, uk / en)

Зараз: «Допомогти покращити гру? Ми збираємо лише безіменну статистику дій — без імен, текстів і фото.»

Пропозиція — на Android окремий текст (на iOS і вебі нинішній лишається):
- uk: «Допомогти покращити гру? Ми збираємо безіменну статистику дій — без імен, текстів і фото — і рекламний ідентифікатор пристрою, щоб знати, яка наша реклама спрацювала. Персональної реклами немає.»
- en: "Help improve the game? We collect anonymous counts of actions — no names, texts or photos — and the device's advertising ID to learn which of our ads worked. No personalised ads."

Перемикач у «Я» на Android: «Статистика і вимірювання реклами» / "Usage statistics and ad measurement" (зараз: «Безіменна статистика використання»).

## Політика приватності (речення для сайту, uk / en)

До розділу про аналітику:
- uk: «Лише в застосунку для Android і лише якщо ви погодились на статистику, ми також передаємо Google рекламний ідентифікатор пристрою, щоб дізнатися, яка наша реклама привела нових організаторів і учасників. Ми не показуємо рекламу і не використовуємо ці дані для персональної реклами. Згоду можна відкликати будь-коли: «Я» → перемикач статистики; рекламний ідентифікатор можна скинути або вимкнути в налаштуваннях Android.»
- en: "Only in the Android app, and only if you agreed to statistics, we also share the device's advertising ID with Google to learn which of our ads brought new organizers and players. We show no ads and do not use this data for personalised advertising. You can withdraw consent at any time in "Me" → the statistics switch; you can reset or turn off the advertising ID in Android settings."

## Play Console (робить власник)

1. **App content → Advertising ID:** «Does your app use advertising ID?» → **Yes**. Призначення: **Analytics**, **Advertising or marketing**.
2. **Data safety → Device or other IDs:** уже «так»; додати мету **Advertising or marketing**; лишити «необов'язково» (лише за згодою).
   - Sharing: обережна відповідь — **так, Advertising or marketing** (ідентифікатор іде в Google Ads для вимірювання реклами). Альтернатива «ні, Google — обробник» спірна для реклами; рекомендую обережну.
3. **Contains ads:** лишається **No** — застосунок реклами не показує.
4. Заповнити разом із поданням 1.0.1: для targetSdk 33+ з дозволом AD_ID у маніфесті випуск заблоковано, доки декларацію Advertising ID не заповнено.
5. Тексти банера, політики й Data safety мають казати одне й те саме.

## App Store

Без змін: IDFA не використовуємо, ATT не потрібен, «Data Used to Track You» — немає.
