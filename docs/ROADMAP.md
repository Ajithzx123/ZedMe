# ASCEND — Roadmap

How to read this: phases run in order. Each phase ends with something you **use daily**. A task
is ticked only when it meets the Definition of Done in [PLAN.md §2](PLAN.md#2-quality-bar-non-negotiable).
The "why" for each choice is in [PLAN.md](PLAN.md) and [DECISIONS.md](DECISIONS.md).

**Status key:** ☐ not started · ◐ in progress · ☑ done

| Phase | Name | Outcome | Status |
|-------|------|---------|--------|
| 0 | Foundation & tooling | A clean, strict, tested skeleton that builds and runs on Android | ◐ |
| 1 | Today, habits, check-in | Daily command centre used every day, no AI | ☐ |
| 2 | Body & Mind | Workouts, measurements, nutrition, recovery tracking, journal | ☐ |
| 3 | Career & Trading | Learning roadmap, projects, prop accounts, trade journal + analytics | ☐ |
| 4 | Finance & Life | Expenses, debts, EMIs, savings, milestones | ☐ |
| 4.5 | Sync & encrypted backup | Supabase backup + restore to a new phone | ☐ |
| 5 | AI coach | Backend + briefing, reflection, chat, reviews, cost controls | ☐ |
| 6 | Integrations & polish | Health Connect, voice, photos, achievements | ☐ |

---

## Phase 0 — Foundation & tooling

**Goal:** before any feature, the project has the structure, rules, and safety nets that keep
quality high for the whole year.

| # | Task | Acceptance criteria | Status |
|---|------|---------------------|--------|
| 0.1 | Plan docs | PLAN.md, ROADMAP.md, DECISIONS.md, CLAUDE.md written and agreed | ☑ |
| 0.2 | Git + .gitignore | Repo initialised, generated files and env files ignored. Work is on `feat/phase-0-foundation`; first commit pending your go-ahead | ◐ |
| 0.3 | Project skeleton | Folder structure per PLAN §4.2; `main.dart` bootstraps a 5-tab shell. Widget test passes; **running on an Android emulator or phone is still to verify** (Android licences not yet accepted on this machine) | ◐ |
| 0.4 | Strict analysis | `very_good_analysis` + strict-casts/inference/raw-types; `flutter analyze --fatal-infos` reports zero issues | ☑ |
| 0.5 | Core utilities | `Clock`, day-boundary logic, `Result`/`AppFailure`, redacting logger, global error handlers, all unit-tested | ☑ |
| 0.6 | Design tokens + themes | Emerald tokens, light/dark `ThemeData`, tabular figures; contrast test passes AA for every text/background pair. Inter font pending (D-017) | ☑ |
| 0.7 | Core components v1 | `BigNumber`, `FocusPanel`, `SectionLabel`, `ListRow`, `CheckCircle`, `ThinProgress`, `EmptyState`, `ErrorState`; interaction, semantics, tap-target and reduce-motion tests; goldens in light/dark at normal and 200 % text | ☑ |
| 0.8 | Encrypted Drift | SQLCipher via the sqlite3 build hook; key in secure storage. Tests prove: no plaintext or SQLite header on disk, wrong key and no key are rejected, non-SQLCipher builds refuse to open. **On-device check pending** | ◐ |
| 0.9 | Database conventions | `BaseColumns` mixin (UUID v7, UTC-ms timestamps from `Clock`, soft delete, sync state); `SettingsRepository` is the reference implementation; schema v1 snapshot in `drift_schemas/` | ☑ |
| 0.10 | CI | GitHub Actions workflow written: format, codegen, analyze, tests, 90 % coverage gate, release APK. **Not yet run** (no GitHub remote) | ◐ |
| 0.11 | Large-data seeder | Moved to task 1.1: it needs the Phase 1 tables to generate anything meaningful | → 1.1 |

**Results (9 Dec 2026):** 100 tests passing; line coverage 94.0 % (gate 90 %); analyzer clean.

**Exit criteria:** app launches on Android to a themed 5-tab shell; CI green; all utilities tested.
Remaining: run on Android (accept licences, start an emulator or connect your phone), push to a
GitHub remote so CI runs, make the first commit.

---

## Current state (9 Dec 2026)

- Flutter project at `D:\projects\personal\project2027` (package `project2027`), git initialised,
  working on branch `feat/phase-0-foundation`. Nothing committed yet.
- The pre-plan draft data layer was removed. Its habit and schedule defaults are kept in
  [PHASE-1-SEED-REFERENCE.md](PHASE-1-SEED-REFERENCE.md); `ProgressStats` was kept and tested.
- Design reference: the approved minimal emerald mockup (D-016). A friend's UI suggestions may refine it.

---

## Phase 1 — Today, habits, check-in (no AI)

**Goal:** replace the old tracker with a polished daily command centre. Usable from day one of use.

| # | Task | Acceptance criteria | Status |
|---|------|---------------------|--------|
| 1.1 | Schema v1 + large-data seeder | `tool/seed_large.dart` (3 years of synthetic data, from 0.11); `profile`, `settings`, `habits`, `habit_logs`, `priorities`, `schedule_templates`/`schedule_blocks`, `day_overrides`, `check_ins`, `journal_entries` (basic), `measurements`, `audit_log`; indexes per PLAN §5.2; seed from Project 2027 plan | ✅ Done. Seeder is `lib/data/db/large_seed.dart` (`seedLargeHistory`), exercised by `test/data/schema_seed_test.dart` (UI-path queries < 10 ms on 3 years). `profile` is the only table without a UI-path index (one row). `goals` deferred to Phase 4 |
| 1.2 | Domain models | Immutable models with value equality for each aggregate; enums `Pillar`, `DayType` | ✅ Done (`Habit`, `Priority`, `ScheduleBlock`/`DaySchedule`, `CheckIn`, `JournalEntry`, `Measurement`, `UserProfile`). Drift row classes are named `*Row` to avoid clashes |
| 1.3 | Repositories | Habits, Day (priorities/schedule/check-in), Profile, Journal, Body; repository tests on in-memory DB ≥ 90 % | ✅ Done: `test/data/repositories_test.dart`; 126 tests, 92.1 % overall coverage |
| 1.4 | Progress use cases | Score, streaks, pillar rates, weekly scorecard; day-boundary (3 AM) handling; ≥ 95 % coverage incl. edge cases (no habits, archived habits, gaps, midnight) | ✅ Done: `ProgressStats` rewritten on `Habit` models (score, streaks, rates, pillar rates, weekly scorecard, plan start, archived habits, DST-safe day maths); 100 % coverage of it and `core/day.dart` |
| 1.5 | Legacy import | Old shared_preferences data imported once; test with recorded legacy JSON | ✅ Done from the documented layout (no real export existed): `LegacyImporter` + `test/fixtures/legacy_*.json`; one transaction, runs once, malformed data fails cleanly. **Not yet wired to app start** (do it with the Today screen, 1.7) |
| 1.6 | App lock | Biometric/PIN on launch and after 2 min in background; can be turned off; `FLAG_SECURE` toggle | ☐ |
| 1.7 | Today screen | Greeting, Day N, day-type switch, schedule timeline with current block, 3 priorities, habit checklist grouped by pillar, score ring, evening check-in card; 1-tap tick < 50 ms; empty/error states; widget tests | ☐ |
| 1.8 | Evening check-in | Sheet with wake time, mood, energy, 3 text fields; saves offline; edit later; local reminder at configured time | ☐ |
| 1.9 | Progress screen | Six pillar cards (7/30-day), 30-day mission, milestones, streaks, 30-day score chart, heatmap, weekly scorecard | ☐ |
| 1.10 | Journal screen (basic) | Timeline of check-ins + free entries; add/edit/delete entry | ☐ |
| 1.11 | Profile screen | Name/dates, habits editor (add/rename/pillar/kind/archive, reorder), schedule editor per day type, reminder time, theme, lock settings | ☐ |
| 1.12 | Coach tab placeholder | Honest "coming in Phase 5" screen describing what it will do; no fake AI | ☐ |
| 1.13 | Data export | Export all data as JSON via Android share sheet | ☐ |
| 1.14 | Crash reporting | Crashlytics with no user content; opt-out setting | ☐ |
| 1.15 | Integration tests | Tick habit, add priority, complete check-in, override day type — on emulator | ☐ |
| 1.16 | Performance pass | Profile mode with 3-year seed: cold start < 1.5 s, no janky frames on Today/Progress; numbers recorded below | ☐ |
| 1.17 | Release build | Signed release APK installed on your phone | ☐ |

**Exit criteria:** you use ASCEND instead of the old tracker for 7 consecutive days with no crash
or data loss.

**Performance results:** _(filled in at 1.16)_

---

## Phase 2 — Body & Mind

| # | Task | Acceptance criteria | Status |
|---|------|---------------------|--------|
| 2.1 | Fitness schema + exercise library | Seeded library (upper/lower split exercises); migration test v1→v2 | ☐ |
| 2.2 | Programmes | Create/edit weekly programme; Today shows today's workout card | ☐ |
| 2.3 | Workout logging | Sets/reps/weight/rest, rest timer, finish summary, PR detection | ☐ |
| 2.4 | Measurements & charts | Weight, waist, others; trend charts with downsampling | ☐ |
| 2.5 | Nutrition & water | Protein and water quick-add with daily targets | ☐ |
| 2.6 | Sleep & recovery log | Bed/wake time, quality; weekly average | ☐ |
| 2.7 | Progress photos | Encrypted private storage, compressed, never in gallery | ☐ |
| 2.8 | Habit consistency trends | Longest streak, weekly and monthly consistency per habit; missed days shown without shaming | ☐ |
| 2.9 | Mood & focus | Mood log; focus timer sessions; breathing exercise | ☐ |
| 2.10 | Full journal | Kinds, filters, FTS5 search, weekly reflection prompt | ☐ |
| 2.11 | Body & Mind detail screens | Opened from Progress; stats and history | ☐ |
| 2.12 | Tests + performance pass | Coverage targets held; profile-mode check recorded | ☐ |

**Exit criteria:** every gym session for 2 weeks is logged in ASCEND.

---

## Phase 3 — Career & Trading

| # | Task | Acceptance criteria | Status |
|---|------|---------------------|--------|
| 3.1 | Learning roadmap | Frontend/Backend/AI tree with progress | ☐ |
| 3.2 | Learning sessions | Duration, topic, notes; weekly hours; Today learning target | ☐ |
| 3.3 | Projects & practice | Projects with GitHub links/status; practice log | ☐ |
| 3.4 | Interview prep & resume checklist | Question bank with self-rating | ☐ |
| 3.5 | Prop accounts | Firm, size, phase, targets, drawdown limits, status, payouts | ☐ |
| 3.6 | Trade journal | Full trade form, screenshots, rule checks, emotional state | ☐ |
| 3.7 | Trading analytics | Win rate, avg R:R, profit factor, net R, max DD, by session/setup/account, rule-violation cost; tested against hand-computed fixtures | ☐ |
| 3.8 | Drawdown warnings | Warns before daily/max drawdown limits from account rules | ☐ |
| 3.9 | Today integration | Trading plan / no-trade reminder card | ☐ |
| 3.10 | Tests + performance pass | 1,000-trade dataset analytics < 100 ms | ☐ |

**Exit criteria:** every trade for 2 weeks journaled; weekly analytics reviewed from the app.

---

## Phase 4 — Finance & Life

| # | Task | Acceptance criteria | Status |
|---|------|---------------------|--------|
| 4.1 | Transactions & categories | Integer-paise money; quick-add from Today; daily spending card | ☐ |
| 4.2 | Budgets | Monthly per-category budgets with progress | ☐ |
| 4.3 | Debts, cards, EMIs | Due dates, schedules, local reminders | ☐ |
| 4.4 | Payoff planner | Snowball vs avalanche comparison (pure, tested) | ☐ |
| 4.5 | Savings & emergency fund | Goals with progress; net worth snapshots | ☐ |
| 4.6 | Life pillar | Milestones, goals, experiences, books, important dates, reflections | ☐ |
| 4.7 | Monthly summary (non-AI) | What improved / didn't, computed from records | ☐ |
| 4.8 | Tests + performance pass | Coverage held; profile-mode check recorded | ☐ |

**Exit criteria:** all expenses for one month recorded; monthly summary reviewed.

---

## Phase 4.5 — Sync & encrypted backup

| # | Task | Acceptance criteria | Status |
|---|------|---------------------|--------|
| 4.5.1 | Supabase project | Tables mirror local schema; RLS on every table; SQL migrations in repo | ☐ |
| 4.5.2 | Auth | Supabase sign-in on device; tokens in secure storage | ☐ |
| 4.5.3 | E2E encryption | Sensitive text encrypted on device with passphrase-derived key | ☐ |
| 4.5.4 | Outbox push / cursor pull | Idempotent, batched, background; LWW conflicts; tests for offline edits on two devices | ☐ |
| 4.5.5 | File sync | Photos/screenshots to private bucket | ☐ |
| 4.5.6 | Restore | Fresh install → sign in → passphrase → full data restored (tested manually + automated) | ☐ |
| 4.5.7 | Delete everything | Local + cloud deletion with confirmation | ☐ |

**Exit criteria:** restore to a second device/emulator reproduces all data exactly.

---

## Phase 5 — AI coach

| # | Task | Acceptance criteria | Status |
|---|------|---------------------|--------|
| 5.1 | Model selection | Model(s) and prices chosen from the provider's official pricing page; recorded in DECISIONS.md | ☐ |
| 5.2 | Backend skeleton | FastAPI, uv, ruff, mypy strict, pytest; JWT verification; `/v1` routes; CI job | ☐ |
| 5.3 | LLM provider interface | OpenAI Responses implementation + fake for tests | ☐ |
| 5.4 | Context scoping | Scope map + tests proving no cross-pillar leakage | ☐ |
| 5.5 | Budget & usage | Per-request token/cost logging; hard monthly stop; usage screen in app | ☐ |
| 5.6 | Consents | Per-category AI consent in app; sensitive off by default | ☐ |
| 5.7 | Morning briefing | Generated on open after wake-time notification | ☐ |
| 5.8 | Evening reflection | After check-in: acknowledge, pattern check, one question, one adjustment; approve to save | ☐ |
| 5.9 | Coach chat | Streaming chat with pillar selection | ☐ |
| 5.10 | Pillar reviews | Workout, trading, finance, career reviews on demand | ☐ |
| 5.11 | Weekly & monthly reports | Scheduled; push notification via FCM | ☐ |
| 5.12 | Approvals | Suggestions stored as pending; applied only on approve; audit log | ☐ |
| 5.13 | Safety tests | Boundary prompts (medical, trading signals, crisis) produce safe responses | ☐ |

**Exit criteria:** 2 weeks of daily briefings + reflections under budget, no unapproved changes.

---

## Phase 6 — Integrations & polish

| # | Task | Status |
|---|------|--------|
| 6.1 | Health Connect (Galaxy Watch 4 data where available): steps, sleep, heart rate | ☐ |
| 6.2 | Voice journaling (on-device STT first) | ☐ |
| 6.3 | Photo input to coach (meals, trade screenshots) with consent | ☐ |
| 6.4 | Achievements (earned from real records only) | ☐ |
| 6.5 | Home-screen widget (today's score + habits) | ☐ |
| 6.6 | iOS build target evaluation | ☐ |

---

## Change log

| Date | Change |
|------|--------|
| 2026-12-09 | Roadmap created. Phase 0 started. |
| 2026-12-09 | Phase 0 built: skeleton, strict lints, core utilities, emerald design system, encrypted database, CI workflow. Cannabis/porn tracking removed from the project. Design changed to minimal emerald (D-016). |
