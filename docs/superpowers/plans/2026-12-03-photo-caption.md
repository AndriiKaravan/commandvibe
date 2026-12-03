# Photo Caption Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A player can add a short optional caption to their own photo of a day; everyone who sees the photo in full sees it under the photo.

**Architecture:** The caption is a field of the stored submission. It travels with the photo upload (header `x-photo-caption`, percent-encoded, so the text never lands in a URL and its logs) and can be changed alone through `PUT …/submission/caption` under exactly the rules of replacing the photo. Views carry it only where the photo is seen in full. The app asks for it in the submit sheet and in the day window, and shows it in the feed card and on the photo page.

**Tech Stack:** NestJS + TypeScript (server, Jest e2e with memory storage), Flutter (app, widget tests).

**Spec:** this file, section "Design" (owner decisions of 2026-12-03 in `mainprojectmanagement/tasks/commandvibe/2026-12-03-design-wave2.md`).

## Design

- Owner: "підпис — поведінка така як і у фото": set with the photo; changed only while the photo itself could be replaced (my photo, visible, day open, before the reveal, game not finished).
- Optional, at most **140** characters after trimming; line breaks and runs of spaces become one space; control characters are dropped. Empty means no caption.
- Who sees it: the author always; others only with `access: 'full'` (a blurred photo shows no caption — it would spoil the task). The meeting-room TV shows none (my call: YAGNI).
- Replacing the photo without the header keeps the caption; with the header (even empty) sets it.
- Moderation: a complaint about a photo covers its caption; hiding the photo hides both (nothing new).
- Export "my data": `captions.json` with `{ day, text }` of my captions.
- Event: a caption change emits `submission.caption` `{dayIndex, memberId}`; the app reloads photo lists on it.
- App copy (uk/en): field label "Підпис (необов'язково)" / "Caption (optional)"; edit action "Змінити підпис" / "Edit caption"; save "Зберегти" (existing key `commentSave` if present, otherwise new). Shown in the feed and on the photo page as **Name** caption, like a photo app.

## Global Constraints

- Shared libraries `ks_core` / `ks_server` are not touched.
- CORS `allowedHeaders` must include `x-photo-caption`, or the web cannot send it.
- Every app build for a device passes `--dart-define=API=<prod>`; backend deploy: candidate → `/health` → traffic.
- Comments in code: English, minimal, only the non-obvious why.

## Review Focus

1. A caption sent with a late photo (after the reveal) is saved — the header rides on the create, which is allowed late. Test in Task 1.
2. A caption change after the reveal, on a hidden photo, or with a stale version is refused (`409 reveal_passed` / `photo_hidden` / `version_mismatch`). Test in Task 1.
3. A blurred photo's view carries no caption to another player. Test in Task 1.
4. Emoji and Cyrillic survive the percent-encoded header round trip. Test in Task 1 (server) and Task 2 (client encodes).
5. A 141-character caption is refused (`400 caption_too_long`) rather than cut. Test in Task 1.

---

### Task 1: Server — store, accept, change and show the caption

**Files:**
- Create: `server/src/photos/caption.ts`, `server/src/photos/caption.spec.ts`, `server/test/caption.e2e-spec.ts`
- Modify: `server/src/data/models.ts` (Submission), `server/src/data/repositories.ts` + memory + firestore + `repositories.contract.ts` (`setCaption`), `server/src/photos/views.ts`, `server/src/photos/photos.service.ts`, `server/src/photos/photos.controller.ts`, `server/src/main.ts` (CORS), `server/src/export/export.service.ts`

**Interfaces:**
- Produces: `Submission.caption?: string`; `SubmissionView.caption?: string`; `normalizeCaption(raw: unknown): string | undefined` (throws `BadRequestException('caption_too_long' | 'invalid_caption')`); `captionFromHeader(value: string | string[] | undefined): string | undefined | null` (null = header absent); `SubmissionRepository.setCaption(groupId, dayIndex, memberId, version, caption: string | undefined): Promise<'ok' | 'mismatch' | 'missing'>`; HTTP `PUT /groups/:id/days/:day/submission/caption` body `{ caption: string, version: string }` → `200` with the `SubmissionView`; header `x-photo-caption` on POST/PUT `…/submission`.

- [ ] **Step 1: Unit tests** `caption.spec.ts`: `normalizeCaption('  Ваза,\n не чашка  ')` → `'Ваза, не чашка'`; `''`/`'   '` → `undefined`; 140 chars ok, 141 throws `caption_too_long`; non-string throws `invalid_caption`; `captionFromHeader(encodeURIComponent('Моя ваза 🏺'))` → `'Моя ваза 🏺'`; `undefined` → `null`; bad `%E0` throws `invalid_caption`.
- [ ] **Step 2: Contract test** for `setCaption`: ok on matching version, `mismatch` on another, `missing` without a photo; ok with `undefined` removes the field.
- [ ] **Step 3: e2e** `caption.e2e-spec.ts` (fixture from `game-fixture.ts`): create with header → own view and another player's full view show caption, the blurred view does not; `PUT …/caption` before reveal changes it and emits `submission.caption`; after reveal → `409 reveal_passed`; hidden → `409 photo_hidden`; wrong version → `409 version_mismatch`; 141 chars → `400 caption_too_long`; late create after reveal keeps the header caption; replace without header keeps caption; feed item carries it; export ZIP has `captions.json`.
- [ ] **Step 4: Run** `npm test -- caption && npm run test:e2e -- caption` → FAIL.
- [ ] **Step 5: Implement.** Reuse the replace checks: extract `checkReplaceable(existing, cell, group, now)` from `checkVersions` and call it from `setCaption` too (plus `game_finished`, `day_not_open`). Controller reads `request.headers['x-photo-caption']`. `toView` sets `caption` when `access === 'full'` or the viewer is the author.
- [ ] **Step 6: Run** unit + all e2e → PASS; `npm run lint`.
- [ ] **Step 7: Commit** `feat(server): a short caption under one's own photo, set with it and changed until the reveal`.

### Task 2: App — write the caption, see it everywhere

**Files:**
- Modify: `app/lib/features/photos/data/photos_models.dart` (`SubmissionItem.caption`), `photos_repository.dart` (`submit(..., caption)` sends the header; `setCaption(groupId, dayIndex, version, caption)`), `submit_view_model.dart` + `submit_sheet.dart` (optional field, prefilled when replacing), `my_photo_section.dart` (caption under my photo, "Змінити підпис" before reveal opens a small dialog), `feed/ui/feed_card.dart` and `photos/ui/photo_viewer_view.dart` (**Name** caption under the action row), `core/realtime/live_loader.dart` (`submission.caption` in `submissionEvents`), `l10n/app_uk.arb`, `app_en.arb`
- Test: `test/features/photos/caption_test.dart`, plus the existing submit and feed tests

**Interfaces:**
- Consumes: Task 1 HTTP contract.
- Produces: `SubmissionItem.caption: String?`; `PhotosRepository.setCaption(String groupId, int dayIndex, String version, String caption): Future<SubmissionItem>`.

- [ ] **Step 1: Tests:** repository sends `x-photo-caption: Uri.encodeComponent('Моя ваза 🏺')` and no header when the field is empty on create; submit sheet field is limited to 140 and prefilled on replace; `MyPhotoSection` shows the caption and "Змінити підпис" only before reveal and not when hidden; feed card shows "Олена Моя ваза" and nothing for a blurred photo; photo page shows it.
- [ ] **Step 2: Run** → FAIL. **Step 3: Implement.** **Step 4: Run** full `flutter test`, `flutter analyze --fatal-infos`, `dart run tool/unused_l10n.dart`, update goldens with a caption in `feedScene`.
- [ ] **Step 5: Commit** `feat(app): write a caption with the photo and see it under photos`.

### Task 3: Ship

- [ ] Review of the whole branch; fix Critical/Important.
- [ ] Merge to main, push; deploy backend (`tool/deploy_api.sh` → `/health` on candidate → traffic) **before** the web; then `tool/deploy_web.sh`; APK on Samsung.
- [ ] `project-overview.md` 3.14 (API table: new endpoint, header, view field), report, task file.
