# Group news in Slack and Microsoft Teams — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The organizer pastes a Slack or Teams incoming-webhook URL in the panel, and the group's chat news (the same events the Telegram group chat gets) arrives there as a card with an "Open CommandVibe" button.

**Architecture:** A new server module `chat-webhooks` keeps the URL sealed with AES-256-GCM (key `WEBHOOK_URL_KEY` from Secret Manager), lets only allowed HTTPS hosts through, and sends Slack Block Kit or a Teams Adaptive Card with a 5 s timeout. Failed sends go to a small per-group queue that the minute tick retries; three failures in a row turn the hook off and leave a notice for the organizer. A fan-out announcer feeds both Telegram and the webhook from the existing `CHAT_ANNOUNCER` calls. The app gets a card on the panel's Settings tab and a notice when the hook was turned off.

**Tech Stack:** NestJS + Firestore/memory repositories, Node `crypto` and `fetch`; Flutter (ChangeNotifier view model, `AppCard`), l10n uk/en, golden tests.

**Spec:** task `mainprojectmanagement/tasks/commandvibe/2026-12-03-slack-teams-notifications.md` (approved design); spec `docs/specs/2026-11-19-photo-challenge-design.md` §14.

## Global Constraints

- Allowed hosts only: `hooks.slack.com` (Slack); `*.webhook.office.com`, `*.logic.azure.com` (Teams). HTTPS only, port 443 or none, no user info, no redirects followed.
- The URL is a secret: sealed at rest, never in an API answer (only a hint `host…/xxxx`, last 4 characters of the path), never in logs.
- Timeout 5 s per send; failures retried from a queue; 3 failures in a row → hook removed, organizer told in the app.
- No Slack/Teams OAuth apps — incoming webhooks only.
- Same events and texts (UA/EN by group language) as the Telegram group chat; quiet hours hold messages till 08:00 group time, as Telegram does.
- Without `WEBHOOK_URL_KEY` in a Firestore run the feature is off: endpoints answer 404, the card is hidden. Local/memory runs use a fixed dev key.
- Build +9 is not rebuilt; the app part ships in 1.0.1. Server deploy: candidate → health → traffic.
- Privacy-policy sentence, if needed: a draft goes to the hub for the owner; not published here.

## Review Focus

1. A URL on an allowed-looking host that is not one (`hooks.slack.com.evil.com`, `evil.com/hooks.slack.com`, `https://user@hooks.slack.com`, `http://`, `:8443`, IP literals) → refused with `invalid_webhook_url`.
2. A receiver that redirects (3xx) or hangs → counted as a failure, never followed, never blocks the tick beyond 5 s per send.
3. The hook URL leaking through an error message, a log line or `groupView` → it must not.
4. Slack answers 200 with a non-`ok` body on some errors; Teams answers 202 → both read correctly.
5. A group deleted while messages wait in its queue → the tick skips it quietly.

Each line has its test in Tasks 1–3.

---

### Task 1: URL rules and sealing

**Files:**
- Create: `server/src/chat-webhooks/webhook-url.ts`, `server/src/chat-webhooks/webhook-url.spec.ts`
- Create: `server/src/chat-webhooks/sealing.ts`, `server/src/chat-webhooks/sealing.spec.ts`

**Interfaces:**
- Produces: `type WebhookKind = 'slack' | 'teams'`; `parseWebhookUrl(raw: unknown, kind: unknown): { kind: WebhookKind; url: string }` (throws `BadRequestException('invalid_webhook_url' | 'wrong_kind')`); `webhookHint(url: string): string`; `class UrlSealer { constructor(key: Buffer); seal(url): string; open(sealed): string }` with format `v1.<iv b64url>.<tag b64url>.<data b64url>`; `sealerFromEnv(storage): UrlSealer | undefined`.

- [ ] Tests: accepts `https://hooks.slack.com/services/T/B/x` as slack and `https://prod-12.westeurope.logic.azure.com:443/workflows/…` and `https://acme.webhook.office.com/webhookb2/…` as teams; refuses every case in Review Focus 1, a non-string, a URL over 2048 chars; `wrong_kind` when a Slack URL is sent as teams; hint is `hooks.slack.com…/` + last 4 chars of the path. Sealer: round trip; two seals of one URL differ; a tampered sealed string throws; a key of wrong length throws at construction; `sealerFromEnv('firestore')` without the env var is undefined, `('memory')` gives a dev sealer.
- [ ] Run, see them fail; implement; run, see them pass. Commit.

### Task 2: Storage, sender and the announcer

**Files:**
- Modify: `server/src/data/models.ts` (Group: `chatWebhook?: { kind; sealed; hint; failures: number; queue?: { sendAt: Date; items: ChatNews[] } }`, `chatWebhookLostAt?: Date`), `server/src/data/repositories.ts` (`listWebhookDue(now): Promise<Group[]>`), memory + Firestore repositories, `repositories.contract.ts`
- Create: `server/src/notifications/chat-texts.ts` (texts moved out of `TelegramAnnouncer`, which keeps its output byte-for-byte), `server/src/chat-webhooks/webhook-sender.ts`, `webhook-announcer.ts` + specs
- Modify: `server/src/telegram/telegram-announcer.ts` (uses `chat-texts`)

**Interfaces:**
- Produces: `type ChatNews = { text: string; url: string }` and `chatTexts.dayOpened(lang, day) …` for the four events (Telegram appends ` url`); `interface WebhookSender { send(kind, url, news, language): Promise<'sent' | 'failed'> }`, `HttpWebhookSender` (fetch, `redirect: 'manual'`, `AbortSignal.timeout(5000)`; Slack: 2xx with body `ok`; Teams: 200/202), `FakeWebhookSender` (records, can be told to fail); `WebhookAnnouncer implements ChatAnnouncer, ChatQueueRunner`.
- Payloads: Slack `{ text, blocks: [section mrkdwn text, actions [button "Відкрити CommandVibe"/"Open CommandVibe" url]] }`; Teams `{ type: 'message', attachments: [{ contentType: 'application/vnd.microsoft.card.adaptive', content: { type: 'AdaptiveCard', version: '1.4', body: [TextBlock wrap], actions: [Action.OpenUrl] } }] }`.

- [ ] Tests: Telegram announcer specs unchanged and green; sender builds both payloads exactly, reads Slack `200 invalid_token` and any 3xx/timeout as `failed`; announcer: sends at once when outside quiet hours; holds till 08:00 inside them; a failure queues the news for +1 min and counts 1, the tick's second failure +5 min, the third removes `chatWebhook` and sets `chatWebhookLostAt`; a success resets `failures` to 0 and sends the rest of the queue in order; queue capped at 10; a group gone from storage is skipped; no log line contains the URL (spy on Logger). Contract: `listWebhookDue` returns only groups whose queue is due.
- [ ] Fail, implement, pass. Commit.

### Task 3: API and wiring

**Files:**
- Create: `server/src/chat-webhooks/chat-webhooks.controller.ts`, `chat-webhooks.service.ts`, `chat-webhooks.module.ts`, `server/src/notifications/chat-fanout.ts`; e2e `server/test/chat-webhooks.e2e-spec.ts`
- Modify: `telegram.module.ts` (exports `TELEGRAM_ANNOUNCER` instead of `CHAT_ANNOUNCER`/`CHAT_QUEUE_RUNNER`), `app.module.ts`, `groups.controller.ts` (`groupView` drops `chatWebhook`, adds `chatWebhookKind?`), `tool/deploy_api.sh` (`WEBHOOK_URL_KEY=webhook-url-key:latest` — added only once the owner decided on the secret)

**Interfaces:**
- `GET /groups/:id/chat-webhook` → `{ kind?, hint? }` (owner only); `chatWebhookLostAt` comes with the group itself.
- `PUT /groups/:id/chat-webhook {kind, url}` → `{ kind, hint }`; clears `failures`, queue and `chatWebhookLostAt`. `@RateLimit('link')`.
- `POST /groups/:id/chat-webhook/test` → 204, or 502 `webhook_failed` (no counting). `@RateLimit('link')`.
- `DELETE /groups/:id/chat-webhook` → 204.
- All: 404 when the sealer is off; `organizer_only` / not-owner as the Telegram owner routes; body validated after the owner check.
- `ChatFanout` provides `CHAT_ANNOUNCER` and `CHAT_QUEUE_RUNNER`, calling Telegram then the webhook, each failure contained.

- [ ] e2e: owner sets, reads hint (never the URL), tests (fake sender records one card), removes; a member and another organizer get 403/404 without validation detail; a group news event reaches both Telegram fake and webhook fake; `GET /groups/:id` JSON contains no `sealed` and no URL; sealer off → 404. Rate limit on test.
- [ ] Fail, implement, pass; full server suites green. Commit.

### Task 4: App

**Files:**
- Create: `app/lib/features/groups/data/chat_webhook_repository.dart`, `app/lib/features/groups/ui/chat_webhook_card.dart`, `chat_webhook_view_model.dart`; tests `app/test/features/groups/chat_webhook_card_test.dart` + golden light/dark
- Modify: `organizer_panel_view.dart` (Settings tab, right column, above the danger zone), `groups_repository.dart` (`GroupSummary.chatWebhookLostAt`), `group_notices.dart` (owner notice "Сповіщення в Slack/Teams вимкнено" with "Налаштувати знову" → `/g/:id/panel?tab=settings`), services wiring, l10n uk/en

**Interfaces:**
- `ChatWebhookRepository`: `Future<ChatWebhookState?> load(groupId)` (null on 404 = feature off), `save(groupId, kind, url)`, `sendTest(groupId)`, `remove(groupId)`; `ChatWebhookState { WebhookKind? kind; String? hint; }`.
- Card: none set → segmented Slack | Teams, one line of how-to for the chosen kind, URL field (key `webhook-url`), "Зберегти"; set → "Slack · hint", "Надіслати перевірку" (`webhook-test`), "Змінити", "Вимкнути" (confirm). Errors under the field: `invalid_webhook_url`, `wrong_kind`; test failure as SnackBar.

- [ ] Widget tests: hidden when load gives null; saving sends kind and trimmed URL; the hint shows, the URL never stays on screen after save; test button calls the repository and shows success/failure; remove asks first; notice appears for the owner only when `chatWebhookLostAt` is set. Goldens light/dark of both states.
- [ ] Fail, implement, pass; full app suite + analyze green. Commit.

### Task 5: Live check, docs, deploy

- [ ] Local: memory server + a local HTTPS-less receiver is not allowed by the rules, so the live check uses the e2e fake and, after deploy with the key, a check by the owner with a real channel (task: real Slack only with the owner).
- [ ] project-overview, report, task summary; privacy sentence draft to the hub if the policy lists chat destinations.
- [ ] Deploy candidate → health → traffic (only after the secret exists; otherwise deploy with the feature off is still safe).
