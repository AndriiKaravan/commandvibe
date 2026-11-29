# Game modes 4–8 and jokers Implementation Plan

> **For agentic workers:** executed inline (superpowers:executing-plans) on `feat/game-modes`.

**Goal:** the organizer can pick voting, relay, comeback, surprise and pair modes in the game setup, and players earn and use jokers for streaks.

**Architecture:** modes are `GameMode` values; the engine branches per mode in `advance`. Who-picks strategies reuse the existing picking/spin flow. Points stay a pure recomputation (`computePoints`) with a new `double` entry kind. Jokers are derived from submissions (earned) minus what is stored on the member (used, given, received).

**Tech Stack:** NestJS + memory/Firestore repositories (server), Flutter MVVM with ChangeNotifier (app).

**Spec:** `mainprojectmanagement/docs/specs/2026-11-19-photo-challenge-design.md` §9, §14. Mode 2 (roulette) and 3 (meeting) already exist.

## Global Constraints

- Mode ids: `vote`, `relay`, `comeback`, `surprise`, `pairs` (beside `auto`, `roulette`, `meeting`).
- Every engine step stays a compare-and-set on the cell; overlapping ticks never open a day twice.
- Players never see the task of a closed day (votes show categories only).
- UA + EN strings for every new text; analyze clean, `dart format`.
- No user-data migration: existing groups keep their mode.

## Decisions (design is silent; §2a spirit: simple, fair, no tracking)

1. **Vote.** At the day's open time the cell goes to `voting` with 3 closed future days as cards (category shown, never the title). Voting ends at 10:00 group time, or 3 h after the open time when it opens at 10:00 or later. One vote per active player, changeable until the end. The winner card's task becomes today's (same swap as the roulette). Ties and no votes → random among the top. The organizer may close voting early.
2. **Relay.** The picker is whoever first sent a visible photo for yesterday's day on time; then the usual 3 h pick window and spin. Day 0, or nobody did yesterday → the weighted roulette picker.
3. **Comeback.** The picker is the active player with the fewest points (ties → the weighted roulette picker among them). Day 0 → weighted picker.
4. **Surprise.** When the day's open time comes, the game draws a hidden moment between the open time and 18:00 group time (at least 2 h before 20:00; if the open time is 16:00 or later, within 2 h after it). The day opens then with a push. Photos sent within 2 h of the opening get ×2 base points (`double` entry, +10). Lateness counts from the real opening.
5. **Pairs.** The day opens at the open time and the game pairs active players at random, preferring people who have not been paired before; with an odd count, one trio. Everyone sends their own photo (they may share one shot); each player sees their partner on Today. Points unchanged.
6. **Jokers.** Each run of 3 days done in a row, each on its day (not late), earns one joker; at most 3 unspent at a time. A joker is used as:
   - **skip:** the day counts as done with 10 points and no photo, if the player has not sent one; only for the current open day;
   - **double:** ×2 base for the current day; used before or after sending;
   - **gift:** passes one unspent joker to another active player of the group.

   Jokers exist in every mode. Spent jokers are stored on the member as `jokers: { used: [{dayIndex, kind}], given: n, received: n }`; earned ones are recomputed.

## Tasks

1. **Server, points:** `double` and `skip` kinds in `computePoints` (inputs: `doubles` with member and day; skips as virtual submissions that get the base points only). Unit tests.
2. **Server, jokers:** `jokers.ts` pure (`earnedJokers(submissions, opensAt, days)`); `JokersService` (balance, use skip/double, gift) with member repo transactions `useJoker` / `giftJoker`; endpoints `GET /groups/:id/me/jokers`, `POST /groups/:id/me/jokers` `{kind, to?}`. Contract + e2e tests.
3. **Server, relay and comeback:** picker strategies in `startPicking`; unit tests in the engine spec, e2e for one relay day.
4. **Server, vote:** cell `vote` field, repo `castVote` (transaction), `voting` state, the engine closing the vote, endpoints `POST /groups/:id/vote` `{option}`, `POST /groups/:id/vote/close` (owner). Today view `vote: {options:[{dayIndex, categories}], deadlineAt, myVote?, counts?}` (counts only after the vote ends). Contract + engine + e2e tests.
5. **Server, surprise:** cell `surpriseAt`; the engine draws it when the day comes due and opens at it; `computePoints` doubles within 2 h; Today shows `surprise: {waiting: true}`. Engine + e2e tests.
6. **Server, pairs:** cell `pairs`; drawn when the day opens; Today `myPair: [{memberId, displayName, avatar}]`. Engine + e2e tests.
7. **App:** setup mode list with a one-line hint per mode; Today cards: voting (3 cards, my choice, deadline), surprise waiting, relay/comeback reason line, my pair; jokers card (balance, skip/double, gift sheet). Model, view-model and widget tests; UA/EN strings.
8. **Gates:** check.sh for both, Firestore contract, e2e_web, overview + report, deploy the backend.

## Review Focus

- Two ticks at once on a voting day must close it once (CAS on `voting`).
- A vote after the deadline → 409; a member removed after voting → their vote ignored.
- A skip used after sending a photo → 409; a double used twice for one day → 409.
- Gift to yourself, or to someone outside the group → 400/404; gift without a joker → 409.
- Surprise: a tick after `surpriseAt` but before the next day must still open the day; missed days open at once.
