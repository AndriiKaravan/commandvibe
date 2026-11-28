# P6b — Telegram: вхід Mini App і бот у чаті групи — план (сервер)

> **Для виконавця:** REQUIRED SUB-SKILL: superpowers:executing-plans (нативно). TDD, кроки з чекбоксами.

**Goal:** учасник входить у гру з Telegram Mini App без PIN (підпис перевіряє сервер), а бот пише в чат групи, коли відкрито день і коли розкрито фото.

**Architecture:** модуль `telegram` на сервері: перевірка `initData` (HMAC за ключем бота), `POST /auth/telegram`, прив'язка `telegramUserId` до учасника при `POST /join`, вебхук бота `POST /telegram/webhook` (секрет у заголовку), прив'язка чату командою `/connect <код>` з кодом із застосунку, відправка в чат через `TelegramApi`. Клієнт Flutter (визначення Mini App, `startapp`, екран вибору імені) — окремий етап, потрібні збірки.

**Tech Stack:** NestJS 11, Node `fetch`, `node:crypto`.

**Spec:** розділ 8 «Telegram-бот», «Telegram Mini App» (вхід — хвиля 1; особисті повідомлення й оформлення — хвиля 2).

## Global Constraints
- Токен бота і секрет вебхука — лише зі змінних середовища (`TELEGRAM_BOT_TOKEN`, `TELEGRAM_WEBHOOK_SECRET`; у Cloud Run через `--set-secrets`), ніколи не логуються й не повертаються.
- Без токена модуль вимкнений: маршрути `404`, відправка нічого не робить.
- У чат іде лише: номер дня, назва групи, посилання на застосунок; без імен і фото. Тихі години 22:00–08:00 за часом групи — не пишемо.
- Збій Telegram не ламає ігрову дію.
- Без docker/збірок/деплою в цьому етапі (диск).

## Рішення поза дизайном (типові)
1. Прив'язка чату: організатор у застосунку отримує одноразовий код (діє 15 хв), додає бота в чат і пише `/connect КОД`.
2. Вхід Mini App: `POST /auth/telegram {initData, token}` → сесія, якщо цей Telegram-користувач уже прив'язаний у групі за `token` (посилання-запрошення); інакше `404 telegram_unlinked` → клієнт показує вибір імені й викликає `POST /join` із `telegram:{initData}`.
3. Свіжість підпису: `auth_date` не старший за 24 год.

### Task 1: `initData` і вхід
**Files:** `server/src/telegram/init-data.ts` (+spec), `telegram.module.ts`, `telegram-auth.controller.ts`, `members.service.ts` (`join` з `telegram`), `data/models.ts` (`Member.telegramUserId`), `server/test/telegram-auth.e2e-spec.ts`
- [ ] Тести: підпис дійсний/підроблений/без hash/старий/зіпсований user; `/auth/telegram` — прив'язаний → сесія, невідомий → `404 telegram_unlinked`, хибний підпис → `401`, без токена бота → `404`; `/join` з `telegram` прив'язує, повторна прив'язка того самого користувача в групі → `409 telegram_taken`.
- [ ] Реалізація; Commit.

### Task 2: Бот: вебхук і прив'язка чату
**Files:** `telegram-api.ts`, `telegram-webhook.controller.ts`, `telegram-link.service.ts`, `groups` (`telegramChatId`), тести
- [ ] Тести: вебхук без/із хибним секретом → `401`; `/connect КОД` у груповому чаті прив'язує чат і відповідає; простроченний/чужий код — ні; код одноразовий; `POST /groups/:id/telegram/link-code` лише власник; `DELETE /groups/:id/telegram` відв'язує.
- [ ] Реалізація; Commit.

### Task 3: Сповіщення в чат
**Files:** `telegram-notifier.ts` (+spec), підключення до `NotificationSources.dayOpened/photosRevealed`
- [ ] Тести: день відкрито → одне повідомлення з номером дня й посиланням, без імен; не пише без прив'язаного чату, у тихі години, повторно за ту саму подію; помилка API не кидається.
- [ ] Реалізація; Commit.

### Task 4: Документація й кроки власника
- [ ] `docs/deploy.md` (секрети, `setWebhook`, BotFather: Mini App URL, команди), `project-overview.md`, звіт.

## Статус (28.11)
Сервер T1–T3 готові й зелені (915 unit / 161 e2e). Не зроблено: клієнт Mini App (визначення Telegram WebApp, `startapp`, екран вибору імені, кнопка «Підключити Telegram» з кодом для організатора) — потрібні збірки; деплой із секретами; `setWebhook`.
