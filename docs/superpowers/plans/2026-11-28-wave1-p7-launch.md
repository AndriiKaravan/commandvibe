# P7 — Згода, GA4, «Видалити мої дані», запуск — план

> **Для виконавця:** REQUIRED SUB-SKILL: superpowers:executing-plans (нативно). Кроки з чекбоксами; TDD.

**Goal:** учасник дає згоду при першому вході (з посиланнями на політики), може видалити свої дані; аналітика GA4 вмикається лише після згоди й без імен, текстів і фото; готовий чек-лист запуску.

**Architecture:** сервер: `DELETE /groups/:id/me` (стирає дані учасника й знеособлює запис), `consent` на учаснику; клієнт: чекбокс згоди на кроці імені, банер згоди на аналітику (за замовчуванням вимкнена), `AppAnalytics` над `firebase_analytics`, кнопка «Видалити мої дані» в «Я».

**Tech Stack:** NestJS 11, Flutter, `firebase_analytics` (Consent Mode через `setConsent`), ARB UA/EN.

**Spec:** `docs/specs/2026-11-19-photo-challenge-design.md` розділи 11 і 13; roadmap рядок P7.

## Global Constraints

- Події аналітики без імен, текстів, фото, id учасників і груп; лише тип дії й число.
- Аналітика вимкнена, доки людина не натисне «Прийняти»; вибір зберігається на пристрої; змінити можна в «Я».
- Рядки лише через ARB (UA і EN); код-коментарі мінімум, англійською.
- Сервер: `server/scripts/check.sh`; застосунок: `app/tool/check.sh`; без симуляторів.
- Не чіпати ks_core і ks_server. Після змін — `.agents/rules/project-overview.md` і звіт у `report/`.

## Рішення поза дизайном (типові; власник може змінити)

1. Посилання на політики — `https://karavanstudio.dev/privacy` і `/terms` (константи в `AppConfig`; сторінки робить задача sitelanding).
2. Згода: чекбокс на кроці імені (текст: розумію правила, дорослий відповідає за запрошених неповнолітніх, організатор може видалити фото); сервер зберігає `consent {at, version}`, якщо клієнт його надіслав, але **не вимагає** (старі клієнти й тести не ламаються).
3. «Видалити мої дані»: фото, коментарі, лайки, сповіщення й токени пуша стираються, запис учасника знеособлюється («Учасник видалений») і вилучається з рейтингу, сесії відкликаються; організатор не може видалити себе так (для нього — видалення групи, пізніше).
4. Банер аналітики показуємо всім (не лише ЄС); за замовчуванням «відхилено».
5. Автовидалення групи через 30 днів і ZIP/колаж — хвиля 2 (за таблицею розділу 14).

## Review Focus

1. Після «Видалити мої дані» не лишається фото, коментарів, лайків, сповіщень і токенів; чужі дані й бали інших не зачеплено; назву можна використати знову.
2. Аналітика не стартує без згоди; відхилення вимикає збір.
3. У подіях аналітики немає особистих даних.

---

### Task 1: Сервер — «Видалити мої дані» і запис згоди

**Files:** `server/src/members/members.service.ts` (+ spec), `members.controller.ts`, `join.controller.ts`, `data/models.ts`, `server/test/delete-my-data.e2e-spec.ts`

**Interfaces:**
- Produces: `DELETE /groups/:id/me` → `204`; `MembersService.deleteSelf(subject, groupId)`; `Member.consent?: { at: Date; version: string }`; `POST /join` приймає `consent?: { version: string }`.

- [ ] **Step 1: Tests** — учасник видаляє себе: його фото/коментарі/лайки/сповіщення зникли, статус `removed`, `displayName` «Учасник видалений», сесії відкликані (старий токен → 401), токени пуша прибрані, подія `member.removed`; інший учасник і його дані цілі; організатор → `403`; повторний виклик → `401`; ім'я можна взяти знову; `consent` зберігається при `POST /join`, відсутній не ламає.
- [ ] **Step 2: Run** (`npx jest src/members && npx jest --config test/jest-e2e.json test/delete-my-data`) — FAIL.
- [ ] **Step 3: Implement** `deleteSelf` (статус → `removed`, нове ім'я й `nameKey` `deleted_<id>`, `sessions.revokeSubject`, `cleanup.deleteMemberData`, `PushService.removeAllOf('m:<id>')`, подія), маршрут, `consent` у `join`.
- [ ] **Step 4: Run** `./scripts/check.sh` — PASS.
- [ ] **Step 5: Commit** `feat(members): delete my data and record consent`.

### Task 2: Клієнт — згода при вході й посилання на політики

**Files:** `app/lib/core/app_config.dart`, `features/join/*` (крок імені), ARB, тести

- [ ] Тести: кнопка «Далі» на кроці імені неактивна, доки чекбокс не відмічено; тап по посиланню відкриває URL політики (через абстракцію відкриття посилань); запит `POST /join` містить `consent.version`.
- [ ] Реалізація; ARB UA/EN з текстом про дітей і організатора.
- [ ] Commit `feat(app): consent on first join with policy links`.

### Task 3: Клієнт — аналітика за згодою

**Files:** `app/lib/core/analytics/*`, `pubspec.yaml` (`firebase_analytics`), `app.dart`, ARB, тести

**Interfaces:** `AnalyticsPort { Future<void> setCollection(bool); Future<void> log(String name, [Map<String, Object>? params]); }`, `AnalyticsConsent` (збережений вибір: `unknown|granted|denied`), `AppAnalytics` (`log` ігнорується, доки не `granted`; `grant()`/`deny()` змінюють збір і зберігають вибір), `ConsentBanner`.

- [ ] Тести: без вибору — `log` нічого не шле й збір вимкнено; `grant` вмикає, `deny` вимикає й нічого не шле; вибір переживає перезапуск (пам'ять на пристрої); події без особистих даних (сховані імена/тексти відфільтровані білим списком назв і параметрів); банер з'являється лише при `unknown`.
- [ ] Реалізація; події: `join_group`, `photo_submitted`, `like_given`, `comment_added`, `push_enabled`, `data_deleted`.
- [ ] Commit `feat(app): analytics with consent banner`.

### Task 4: Клієнт — «Видалити мої дані» і перемикач аналітики в «Я»

**Files:** `features/profile/*`, `groups_repository`/`members` data, ARB, тести

- [ ] Тести: кнопка → діалог підтвердження → `DELETE /groups/:id/me` → вихід на головну; скасування нічого не шле; помилка показує повідомлення; перемикач аналітики змінює вибір.
- [ ] Реалізація, push `signOut`, подія `data_deleted` (до виходу, лише якщо згода).
- [ ] Commit `feat(app): delete my data and analytics switch`.

### Task 5: Наскрізна перевірка, документація, чек-лист запуску

- [ ] `tool/e2e_web.mjs`: згода на вході (чекбокс), «Видалити мої дані» → учасник зникає з рейтингу.
- [ ] Контракт/чек: `server/scripts/check.sh`, `app/tool/check.sh`.
- [ ] `docs/launch-checklist.md` (пристрої Samsung/iPhone/веб, кроки власника в консолях, політики, App Check, deploy), `project-overview.md` (версія), звіт у `report/`.
- [ ] Commit `docs(p7): launch checklist, overview and report`.
