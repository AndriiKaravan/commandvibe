# CommandVibe — стан стеку хвиль 2–3

Оновлено: 2026-11-29. Стан коду, живого бекенду і preview.

## Стек гілок

`main` = `c563481`. Над ним одна лінійна послідовність, 98 комітів. Кожна гілка стоїть на попередній, тож злиття в `main` — один fast-forward до `fix/link-race`.

| Гілка | Верхівка | Що в ній |
|---|---|---|
| `feat/launch-hardening` | `ce4eb0a` | GA4-воронка, онбординг організатора, 200% тексту, кеш вебу, тік на 200 груп, темп Telegram |
| `feat/game-modes-only` | `88e35ca` | Режими: естафета, шанс відігратися, голосування, раптова клітинка, пари. Джокери за серії. Чиста межа: `feat/game-modes` містить ще й коміти прив'язки акаунта, бо force-push заборонено |
| `feat/account-linking` | `4055154` | Вхід учасника з нового пристрою через Google/Apple без PIN; перегляди фото для автора |
| `feat/hr-extended-packs` | `dced909` | HR-звіт: динаміка, відділи, порівняння з попередньою грою. Сезонні пакети весна, літо, тімбілдинг |
| (preview-channel) | `3017b80` | Origin preview на API, скрипт демо, таблиця пакетів |
| `feat/camera-only` | `79ea0a5` | «Лише з камери» |
| `feat/final-video` | `e7180c4` | Фінальне відео 30–60 с, «не показувати у фіналі» |
| `feat/store-prep` | `441669e` | Тексти сторів, відповіді про приватність, чек-лист релізу, скріншоти |
| `feat/security-audit` | `e43097c` | Ліміти частоти, матриця чужого доступу, анонімність підказок Санти |
| `feat/observability` | `96691e2` | JSON-логи, метрики, конфіги сигналів, web `app_exception` |
| `chore/firebase-admin-14` | `737c9f5` | Production `npm audit` чистий |
| `release/wave2` | `5dd5d7a` | Звідна гілка до preview-refresh, демо однією командою |
| `feat/help-empty-states` | `45dd7c9` | «Як грати» / «Як вести гру», порожні стани, повтор після помилок |
| `feat/repeat-game` | `1c3b0a0` | «Нова гра з цією командою» |
| `fix/stack-review` | `6aef8bd` | 21 виправлення за наскрізним рев'ю (`report/report_20261129_0830.md`) |
| `fix/link-race` | `5174a7c` | Один акаунт Google/Apple — один учасник групи навіть при одночасних прив'язках |

## Що на живому

- **API**: Cloud Run `commandvibe-api`, ревізія `commandvibe-api-00073-tid`, 100% трафіку. Це код `fix/link-race`, тобто весь стек.
  - Сервер сумісний із вебом, що зараз на живому сайті: нові поля лише додаються.
  - Посилання на фото тепер запечатані (AES-GCM). Ті, що були видані до деплою, перестали працювати, але вони й так живуть лише 5–10 хвилин.
- **Веб на живому сайті** (`commandvibe.karavanstudio.dev`) — код хвилі 1, **стек туди не викладено**.
- **Preview** `wave2`: https://commandvibe-ks--wave2-0bk2xn3k.web.app, діє до 2026-12-13. Там код `fix/stack-review`; `fix/link-race` змінює лише сервер.
- **Демо-групи** не створено: `bash tool/demo_preview.sh` після `gcloud auth application-default login`.

## Перевірки на `fix/link-race`

- **Зелені:**
  - сервер, `server/scripts/check.sh`: unit 1026 (2 пропущено), e2e 276, lint, typecheck, build, синхронізація копій бібліотек;
  - застосунок: `flutter analyze` чистий, `flutter test` 664;
  - браузер: `tool/e2e_web.mjs`.
- **Не запущено: контрактний набір на емуляторі Firestore.** Потрібна Java, а її встановлення на цю машину — рішення власника. Варіанти:
  - запустити в CI: Actions → `server-firestore-contract` на `fix/link-race`;
  - або встановити JDK і виконати `bash tool/firestore_contract.sh`.

  Після 28.11 у наборі з'явились нові атомарні методи:
  - `CellRepository.transition(..., {absent})`;
  - `SantaRepository.change`;
  - `GroupRepository.changeSanta`;
  - `forgetPersonalInvitesOf`;
  - індекс `accountIndex` в `MemberRepository.update`.

  У пам'яті їх перевірено. Для Firestore цей прогін — останній крок перед злиттям.

## Чекає власника

1. **«ок» на стек** → злиття в `main` (fast-forward) і веб на живий сайт.
2. **Контракт Firestore на емуляторі** (див. вище).
3. **Рішення за рев'ю:**
   - **Firebase Auth.** Видаляти Auth-запис учасника, створений прив'язкою Google/Apple, разом з його даними, якщо цей uid не належить організатору і не прив'язаний в інших групах? Хаб радить видаляти. Якщо ні, записати в політиці.
   - **Тайний Санта.** Коли після вилучення учасника в кільці лишається менше 3 людей: хаб радить скасувати пари зі сповіщенням, нікого не розкриваючи.
4. **Консолі:**
   - ~~увімкнути Crashlytics API і App Check API~~ — зроблено 2026-11-30; App Attest для iOS зареєстровано (`docs/ops.md`, розділ App Check);
   - обмежити API-ключі за таблицею в `docs/ops.md`.
5. **Політика приватності:** дописати 9 пунктів за `docs/store/privacy-answers.md`.
6. **Пакети завдань:** прочитати сезонні пакети (`docs/review/2026-11-29-season-packs.md`).
7. **Пристрої:** ручні тести в кінці хвилі, перелік у `docs/launch-checklist.md`. Додатково — Crashlytics на Android (без Gradle-плагіна) і `outcome: 'verified'` App Check з iPhone та Android.

## Відомі Minor

Зібрані у `report/report_20261129_0830.md`, розділи по областях. Жоден не блокує злиття.
