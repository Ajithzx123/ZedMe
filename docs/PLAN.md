# ASCEND — Master Build Plan

> **Build yourself, one day at a time.**
> A private, offline-first, AI-assisted personal growth app covering six areas of life:
> Body, Mind, Career, Trading, Finance, Life.

This document explains **what** we are building, **how** we will build it, and **why** each
choice was made. It is the reference every coding session follows. If code and this plan
disagree, either the code is wrong or this plan must be updated first — never silently drift.

Related documents:

- [ROADMAP.md](ROADMAP.md) — phases, tasks, acceptance criteria, status.
- [DECISIONS.md](DECISIONS.md) — decision log (what was chosen, alternatives, why).
- [../CLAUDE.md](../CLAUDE.md) — short, enforceable rules for every session.

---

## Contents

1. [Product goals and non-goals](#1-product-goals-and-non-goals)
2. [Quality bar](#2-quality-bar-non-negotiable)
3. [System architecture](#3-system-architecture)
4. [Flutter app architecture](#4-flutter-app-architecture)
5. [Data model and local database](#5-data-model-and-local-database)
6. [Security and privacy](#6-security-and-privacy)
7. [Sync and cloud backup](#7-sync-and-cloud-backup)
8. [Backend (FastAPI)](#8-backend-fastapi)
9. [AI coach](#9-ai-coach)
10. [Design system](#10-design-system)
11. [Performance engineering](#11-performance-engineering)
12. [Testing strategy](#12-testing-strategy)
13. [Tooling, CI and release](#13-tooling-ci-and-release)
14. [Observability](#14-observability)
15. [Feature specifications by pillar](#15-feature-specifications-by-pillar)
16. [Risks and mitigations](#16-risks-and-mitigations)
17. [Glossary](#17-glossary)

---

## 1. Product goals and non-goals

### Goals

| # | Goal | How we know it's met |
|---|------|----------------------|
| G1 | Opening the app each morning tells you what matters today in under 10 seconds. | Today screen loads with schedule, 3 priorities and habits above the fold; cold start < 1.5 s. |
| G2 | Logging the day takes very few taps. | Ticking a habit = 1 tap. Evening check-in ≤ 60 s. |
| G3 | Progress is real, never invented. | Every score is computed from stored records by tested pure functions. |
| G4 | Works fully without internet or AI. | All Phase 1–4 features pass tests in airplane mode. |
| G5 | Sensitive data stays private. | Encrypted DB at rest, app lock, no plaintext secrets, AI sends only consented, scoped context. |
| G6 | AI adds insight where code cannot. | AI is used for reasoning/summaries only; calculations are app code; costs capped. |

### Non-goals (deliberately out of scope)

- Social features: no profiles, followers, feeds, sharing.
- Multi-user / public release. Single user (you). Architecture stays *capable* of multi-user
  (every cloud row has a `user_id`, RLS enforced), but we do not build onboarding for strangers.
- Automatic trading or financial actions. AI analyses; you decide.
- Medical diagnosis. The coach never diagnoses; it points to professionals.
- iOS in the first release. Code stays platform-neutral so iOS is a later build target, not a rewrite.
- Web as a product target. (See [DECISIONS.md](DECISIONS.md) D-007.)

---

## 2. Quality bar (non-negotiable)

"Production quality" is defined concretely here so it can be checked, not argued about.

### Code

- `flutter analyze` reports **zero** issues with the strict analyzer settings in
  `analysis_options.yaml` (`strict-casts`, `strict-inference`, `strict-raw-types`,
  plus the `very_good_analysis` lint set).
- `dart format --set-exit-if-changed .` passes.
- No `dynamic` in app code except at JSON boundaries. No `!` force-unwraps without a comment
  proving non-null. No `print` — use the logger.
- No business logic in widgets. No database or HTTP calls in controllers (only via repositories).
- Every public class and non-obvious function has a doc comment explaining *why*, not *what*.
- No TODOs merged without a linked roadmap item.

### Tests

- Domain (use cases, calculations): **≥ 95 % line coverage**.
- Data (repositories, migrations, sync): **≥ 90 %**.
- Controllers: **≥ 85 %**. Widgets: every screen has at least a smoke test plus tests for each
  interaction; core components have golden tests in light and dark.
- Every Drift schema migration has a migration test against the saved schema snapshot.
- Critical flows (tick habit, add priority, evening check-in, add trade, add expense) have
  `integration_test` coverage on an Android emulator.

### Performance (measured in **profile mode** on a mid-range Android device)

| Metric | Budget |
|--------|--------|
| Cold start to interactive Today screen | < 1.5 s |
| Habit tick → UI updated | < 50 ms |
| Frame build + raster | < 16 ms (no jank in scroll of 1 year of data) |
| Any DB query on the UI path | < 10 ms with 3 years of data |
| Release APK (per ABI) | < 25 MB in Phase 1–4 |
| Memory on Today screen | < 150 MB |

### UX

- Light and dark themes, both meeting WCAG 2.1 AA contrast.
- Works at 200 % system text scale without overflow.
- Every tappable target ≥ 48 × 48 dp; every icon button has a semantic label.
- Respects "reduce motion".
- No shame-based copy. Missed habits are information, not failure.

### Definition of Done (per feature)

A feature is done only when **all** are true:

1. Matches its spec in §15 and the acceptance criteria in ROADMAP.md.
2. Analyzer clean, formatted, tests written and passing, coverage targets held.
3. Works offline. Handles empty, loading, error and large-data states.
4. Light + dark + 200 % text scale checked.
5. Profiled once in profile mode if it renders lists or charts.
6. ROADMAP.md updated; DECISIONS.md updated if a choice was made.

---

## 3. System architecture

```
┌──────────────────────────── Android phone ────────────────────────────┐
│  Flutter app (ASCEND)                                                  │
│   UI (views) ── GetX controllers ── use cases ── repositories          │
│                                                     │                  │
│                     ┌───────────────────────────────┼───────────┐      │
│                     ▼                               ▼           ▼      │
│        Drift + SQLCipher (encrypted)       Sync engine    Secure storage│
│        = source of truth on device         (outbox)       (keys, tokens)│
│                     local notifications · Health Connect (Phase 6)      │
└───────────────────────────────┬────────────────────────────────────────┘
                                │ HTTPS + Supabase JWT
          ┌─────────────────────┴──────────────────────┐
          ▼                                            ▼
┌───────────────────┐                     ┌─────────────────────────────┐
│ Supabase          │                     │ FastAPI backend             │
│  Auth (JWT)       │◄── verifies JWT ────│  AI orchestration           │
│  Postgres + RLS   │                     │  context retrieval / scoping│
│  Storage (files)  │                     │  budget + token accounting  │
└───────────────────┘                     │  scheduled reviews          │
                                          └──────────────┬──────────────┘
                                                         ▼
                                              LLM provider (OpenAI
                                              Responses API, behind an
                                              interface; model chosen
                                              in Phase 5)
```

### Why this shape

- **Device is the source of truth.** The app must work in the gym basement, on the commute and
  when the backend is down. Cloud is backup and AI, never a dependency for daily use (G4).
- **Supabase instead of running Postgres, auth and file storage ourselves.** One managed service
  gives Postgres, Row Level Security, JWT auth and object storage with a free tier. Building
  those ourselves adds risk for zero product value.
- **FastAPI exists only for things the phone must not do:** hold the LLM API key, enforce the AI
  budget, assemble scoped context, run scheduled weekly/monthly reviews. Plain CRUD goes
  phone → Supabase directly under RLS; we do not proxy it through FastAPI (fewer moving parts,
  lower latency).
- **The LLM provider sits behind an interface** so the model or vendor can change without
  touching the app.

---

## 4. Flutter app architecture

### 4.1 Layers

Following the `flutter-apply-architecture-best-practices` skill, adapted to GetX:

| Layer | Contains | May depend on | Must NOT |
|-------|----------|---------------|----------|
| **UI / views** | Widgets, screens | Controllers, design system | Touch repositories, DB, HTTP |
| **UI / controllers** | `GetxController`s holding screen state | Use cases, repositories | Import Flutter widgets (except types like `Color`), call `Get.context` |
| **Domain / models** | Immutable plain-Dart classes (`@immutable`, value equality), enums | Nothing (pure Dart) | Import Drift, Flutter, GetX |
| **Domain / use cases** | Pure business logic (scores, streaks, trading stats, budgets) | Domain models, repository interfaces | Perform I/O directly |
| **Data / repositories** | Map DB/API rows ↔ domain models; single source of truth | Services | Expose Drift rows or JSON maps |
| **Data / services** | Drift database, Supabase client, HTTP client, notifications, secure storage | Packages | Contain business rules |

**Why strict layers:** each layer can be tested on its own (use cases with plain Dart tests,
repositories with an in-memory database, controllers with fake repositories). It also means the
database or backend can change without rewriting screens.

**Why domain models separate from Drift rows:** Drift rows carry storage details (sync columns,
string-encoded dates, soft-delete flags). Screens should never see those. Mapping costs a few
lines per model and buys freedom to change storage.

### 4.2 Folder structure

```
lib/
├── main.dart                     # bootstrap only: init services, run app
├── app/
│   ├── app.dart                  # GetMaterialApp, theme, locale
│   ├── bindings.dart             # global DI (services, repositories)
│   └── routes.dart               # named routes + per-route bindings
├── core/
│   ├── logging/                  # logger setup (no sensitive data)
│   ├── result.dart               # Result<T> / AppFailure
│   ├── clock.dart                # injectable clock (testable "today")
│   └── extensions/
├── data/
│   ├── db/
│   │   ├── database.dart         # Drift database + tables
│   │   ├── tables/               # one file per table group
│   │   ├── daos/                 # Drift DAOs (queries)
│   │   ├── migrations/           # step-by-step migrations
│   │   └── seed.dart             # default habits/schedules
│   ├── repositories/             # one per aggregate (habits, day, body, trading, …)
│   ├── services/                 # secure storage, notifications, supabase, api client
│   └── sync/                     # outbox, push/pull, conflict resolution (Phase 4.5)
├── domain/
│   ├── models/                   # immutable models + enums (Pillar, DayType, …)
│   └── use_cases/                # ProgressStats, TradingStats, BudgetStats, …
└── ui/
    ├── core/
    │   ├── theme/                # tokens, light/dark ThemeData, typography
    │   └── widgets/              # BigNumber, FocusPanel, ListRow, CheckCircle, EmptyState, …
    └── features/
        ├── shell/                # bottom navigation
        ├── today/   {controllers/, views/, widgets/}
        ├── progress/
        ├── coach/
        ├── journal/
        ├── profile/
        ├── body/  mind/  career/  trading/  finance/  life/   # pillar detail screens
        └── lock/                 # app lock screen
```

### 4.3 State management: GetX, with guardrails

GetX is the chosen framework (see D-002). It is powerful but easy to misuse, so these rules apply:

1. **DI:** services and repositories are registered once in `AppBindings` with `Get.put`/
   `Get.lazyPut(..., fenix: true)`. Controllers are created by **route bindings**, so they are
   disposed when the route closes (no memory leaks).
2. **Constructor injection everywhere below the UI.** Repositories receive services via
   constructor; controllers receive repositories via constructor (the binding does `Get.find`).
   Nothing below the controller calls `Get.find`. This keeps all non-UI code testable without GetX.
3. **Reactive state:** controllers expose `Rx` fields; views read them inside the smallest
   possible `Obx`. One giant `Obx` around a screen is forbidden — it rebuilds everything.
4. **Streams:** Drift `watch()` streams are bound with `bindStream` or listened in `onInit`
   and cancelled in `onClose`. The database pushes changes; controllers never poll.
5. **Navigation** uses named routes in `routes.dart`. No `Get.context` in controllers;
   dialogs/snackbars are triggered by the view reacting to controller state or via a small
   `UiMessenger` service that can be faked in tests.
6. **No GetX "magic" storage** (`GetStorage`) — all persistence goes through Drift.

### 4.4 Error handling

- Repositories return `Result<T>` (`Ok`/`Err(AppFailure)`) for operations that can fail
  (network, sync, file I/O). Local DB writes that "cannot fail" in normal use throw and are
  caught by a global handler that logs and shows a non-blocking message.
- `FlutterError.onError` and `PlatformDispatcher.instance.onError` route uncaught errors to the
  logger and crash reporter (§14).
- Every screen has explicit empty, loading and error states. No spinners that never end.

### 4.5 Time

All "what day is it" logic goes through an injectable `Clock`, so tests can freeze time and the
app behaves correctly around midnight. Days are stored as `yyyy-MM-dd` strings in local time
(a logged habit never moves to another day because of time zones). A day "ends" at a
configurable hour (default 3:00 AM), so ticking a habit at 1 AM still counts for the previous day.

---

## 5. Data model and local database

### 5.1 Technology: Drift on SQLite, encrypted with SQLCipher

- **Why Drift:** type-safe SQL, reactive `watch()` streams (UI updates automatically on change),
  real migrations with schema snapshots and generated migration tests, background isolate
  execution so queries never block the UI thread.
- **Why SQLite/SQLCipher over Hive/Isar:** relational queries (stats across trades, habits,
  expenses by date range) are core to the app; SQL indexes make them fast. SQLCipher gives
  full-database AES-256 encryption.

### 5.2 Conventions for every table

| Column | Type | Why |
|--------|------|-----|
| `id` | TEXT UUID v7 | Generated on device, globally unique, so offline-created rows sync without collisions. v7 is time-ordered (good index locality). **Not** autoincrement integers. |
| `created_at` | INTEGER (UTC ms) | Audit and sorting. |
| `updated_at` | INTEGER (UTC ms) | Conflict resolution (last-writer-wins). |
| `deleted_at` | INTEGER nullable | Soft delete, so deletions sync. Hard purge after successful sync + 30 days. |
| `sync_state` | INTEGER | 0 = synced, 1 = pending push. Drives the outbox. |

Days are `TEXT 'yyyy-MM-dd'`. Money is stored as **integer paise** (never floating point).
Trade prices are stored as `TEXT` decimals parsed with the `decimal` package (no float rounding
errors in P&L).

**Indexes:** every column used in a `WHERE` on the UI path gets an index —
`habit_logs(day)`, `habit_logs(habit_id, day)` unique, `priorities(day)`, `trades(account_id, opened_at)`,
`transactions(day)`, `journal_entries(day)`, etc. Each index is justified by a query in a DAO.

### 5.3 Tables by phase

| Group | Tables | Phase |
|-------|--------|-------|
| Identity | `profile`, `goals`, `settings` | 1 |
| Planning | `schedule_templates` (per day type), `schedule_blocks`, `day_overrides`, `priorities` | 1 |
| Habits | `habits` (title, pillar, target days/week, archived), `habit_logs` | 1 |
| Check-ins | `check_ins` (mood, energy, wake time, went well, challenge, improvement) | 1 |
| Fitness | `exercises`, `programs`, `program_days`, `workouts`, `workout_sets`, `measurements`, `nutrition_logs`, `sleep_logs`, `progress_photos` | 2 |
| Mind | `journal_entries` (kind: reflection/gratitude/free), `mood_logs`, `focus_sessions` | 2 |
| Career | `roadmap_items`, `learning_sessions`, `projects`, `practice_logs`, `interview_prep` | 3 |
| Trading | `prop_accounts`, `account_rules`, `trades`, `trade_attachments`, `payouts`, `trading_rules`, `rule_checks` | 3 |
| Finance | `transactions`, `categories`, `budgets`, `debts`, `emis`, `savings_goals`, `net_worth_snapshots` | 4 |
| Life | `milestones`, `life_goals`, `experiences`, `books`, `important_dates`, `reflections` | 4 |
| AI | `ai_conversations`, `ai_messages`, `ai_summaries`, `ai_approvals`, `ai_consents` | 5 |
| System | `outbox`, `sync_cursors`, `audit_log`, `notification_schedules` | 1 / 4.5 |

Files (progress photos, trade screenshots) are stored **outside** the database in the app's
private directory, compressed (≤ 1600 px long edge, WebP/JPEG q80), referenced by path, and
uploaded to Supabase Storage on sync.

### 5.4 Migrations

- `schemaVersion` bumps with every schema change. Each version gets a schema snapshot
  (`drift_dev schema dump`) committed to `drift_schemas/`, plus generated step-by-step migration
  code and a migration test. **Never** edit a released migration.
- Seed data (default habits from Project 2027, default schedules) runs only in `onCreate`.

### 5.5 Legacy import

The first Project 2027 tracker stored data in `shared_preferences`. A one-time importer maps
those checkmarks (by index) to the seeded habits and the notes to check-ins, then sets a flag
so it never runs again. It is covered by a test with recorded legacy JSON.

---

## 6. Security and privacy

Journal entries, finances, trading records and body photos are sensitive. Treat the phone as
something that can be lost.

| Threat | Control |
|--------|---------|
| Phone lost/stolen, or someone opens it | **App lock** (`local_auth`: fingerprint/face, fallback device PIN) on launch and after N minutes in background. |
| Database file copied off device | **SQLCipher** encryption. 256-bit random key generated on first run, stored in Android Keystore via `flutter_secure_storage`. |
| Android auto-backup leaks data to Google Drive | `android:allowBackup="false"` and `fullBackupContent` exclusions. Our own encrypted backup replaces it (§7). |
| Screenshots / app switcher preview of journal | `FLAG_SECURE` on sensitive screens (journal, finance) — toggle in settings. |
| LLM API key extracted from APK | Key **never** in the app. Only the backend holds it (env var / secret manager). |
| Backend abused | Supabase JWT verified on every request; per-user rate limits; monthly AI budget hard stop. |
| Cloud database breach | RLS on every table (`user_id = auth.uid()`); sensitive text (journal, check-ins) is **end-to-end encrypted** on device before upload (§7.3), so the server only stores ciphertext. |
| AI sees more than needed | Context scoping per request (§9.4); explicit consent per category; sensitive categories off by default. |
| Logs leak personal data | Logger redacts content; crash reports contain no record text, no amounts, no journal. |

User rights built in: **export everything** (JSON + files, Phase 1), **delete everything**
locally and in the cloud (Phase 4.5).

---

## 7. Sync and cloud backup (Phase 4.5)

Decision D-004: hybrid storage. The phone works alone; the cloud is an encrypted backup and the
data source for AI reviews.

### 7.1 Model

- **Outbox pattern:** every local write sets `sync_state = pending` and `updated_at = now` in the
  same transaction. The sync engine pushes pending rows in batches to Supabase (upsert by `id`).
- **Pull:** fetch rows where `updated_at > last_cursor` per table; apply if newer than local.
- **Conflict rule:** last-writer-wins on `updated_at` per row. Acceptable because there is one
  user and usually one device. Habit logs are idempotent (`habit_id + day` unique).
- **Triggers:** app start, app resume, after writes (debounced 30 s), and a periodic
  `workmanager` job on Wi-Fi. Never blocks the UI.
- **Files:** uploaded to a private Supabase Storage bucket at `user_id/…`, referenced by path.

### 7.2 Restore

New phone → sign in → enter backup passphrase → pull all rows and files → rebuild local DB.
Tested end to end before Phase 4.5 is marked done.

### 7.3 End-to-end encryption for sensitive text

Journal bodies and check-in free text are encrypted on device with a key derived from
a backup passphrase (Argon2id → XChaCha20-Poly1305 via `cryptography`/`sodium`). The server stores
ciphertext only. Consequence (accepted): the backend cannot read these for scheduled AI reviews;
the **phone** decrypts and sends only the consented, relevant snippets with an AI request.

---

## 8. Backend (FastAPI) — Phase 5

### 8.1 Responsibilities

1. Verify Supabase JWTs (JWKS) on every request.
2. AI endpoints: chat, morning briefing, evening reflection, pillar reviews, weekly/monthly reports.
3. Context retrieval and scoping (§9.4).
4. Token accounting and budget enforcement.
5. Scheduled jobs (weekly report on Sunday evening, monthly review on the 1st) → push via FCM.

### 8.2 Stack

| Concern | Choice | Why |
|---------|--------|-----|
| Framework | FastAPI + Pydantic v2 | Typed request/response models, async, auto OpenAPI docs. |
| Python | 3.12+, `uv` for dependencies | Fast, reproducible lockfile. |
| DB access | SQLAlchemy 2.0 async + asyncpg to Supabase Postgres | Mature, typed, connection pooling. |
| Migrations | Supabase SQL migrations (single source for schema + RLS) | Schema and RLS live together. |
| LLM | Provider interface; first implementation: OpenAI Responses API | Swap vendors/models without app changes. |
| Jobs | APScheduler in-process (single user) | No extra infrastructure; upgrade to a queue only if needed. |
| Tests | pytest + httpx AsyncClient, LLM provider faked | Deterministic tests, no API spend in CI. |
| Quality | ruff (lint + format), mypy `--strict` | Same zero-warning bar as the app. |
| Hosting | Local during development; later a small container host | Pay only when remote access is needed. |

### 8.3 API shape (versioned under `/v1`)

```
POST /v1/coach/chat            { pillar?, message, consent_scopes[] } → stream
POST /v1/coach/briefing        { day, context }                       → briefing
POST /v1/coach/reflection      { day, check_in, context }             → reflection + suggested change
POST /v1/reviews/{pillar}      { from, to, context }                  → review
GET  /v1/usage                                                       → tokens + cost this month
POST /v1/approvals/{id}        { approve: bool }                     → applies/declines suggestion
```

Context from sensitive categories is sent **by the phone** in the request body (decrypted
locally), only for scopes the user has consented to.

---

## 9. AI coach — Phase 5

### 9.1 Principles

- **AI is optional.** Every Phase 1–4 feature works with AI off or offline.
- **Calculations are code, not AI.** Win rate, streaks, budgets, scores are computed by tested
  Dart/Python functions; the AI receives the computed numbers and explains them.
- **AI never changes data silently.** It proposes; you approve (§9.5).
- **No shame.** Missed days are met with curiosity and one small next step.
- **Boundaries:** no medical diagnosis, no trade signals or profit promises, no investment advice;
  points to qualified professionals when appropriate.

### 9.2 Behaviour (D-005: proactive + on demand)

| Feature | Trigger |
|---------|---------|
| Morning briefing | Local notification at wake time → opens Today; briefing generated on open (not on a server timer, saves tokens if you don't open it). |
| Evening check-in reflection | After submitting the check-in, if AI is enabled. |
| Coach chat | When you send a message. |
| Workout / trading / finance reviews | After logging, or on demand. |
| Weekly report | Sunday evening (scheduled), push notification. |
| Monthly review | 1st of the month (scheduled). |
| Goal adjustment | Only when requested or approved. |

### 9.3 Memory levels

1. **Profile memory** — goals, preferences, schedule, rules.
2. **Pillar memory** — current programme, roadmap, trading rules, budget.
3. **Daily memory** — recent records (bounded window, e.g. 7–14 days).
4. **Pattern memory** — AI-generated weekly summaries stored in `ai_summaries`, reused instead of
   raw history (cuts tokens dramatically).

### 9.4 Context scoping

Each request type declares which scopes it may read. A workout question gets Body scope only —
never credit card balances or journal entries. Scope map lives in one backend module with tests
asserting, for example, "a Body review payload contains no Finance or Mind fields".

### 9.5 Permission levels

| Level | Meaning |
|-------|---------|
| Read | Read permitted records |
| Analyse | Calculate and explain |
| Recommend | Suggest a change (stored as `ai_approvals` row, status `pending`) |
| Execute | Apply the change **only after** you tap Approve; recorded in `audit_log` |

### 9.6 Cost control

- Monthly budget (initially ₹500) enforced in the backend: every call records input/output
  tokens and computed cost in `ai_usage`; requests are refused with a clear message when the
  budget is reached.
- Cheap model for daily chat/briefings; stronger model only for weekly/monthly reviews.
- Short context: summaries instead of full history; prompt caching where the provider supports it.
- Provider-side spending limit and alerts configured as a second safety net.
- **Model and pricing are chosen at the start of Phase 5 from the provider's official pricing page**
  — not fixed now (prices and model names change).

### 9.7 Voice and photos (D-006: text + voice + photos)

- Phase 5: text.
- Phase 6: voice journaling (on-device speech-to-text first; cloud transcription only with
  consent) and photo input (meal photos, trade screenshots) sent to a vision-capable model with consent.

---

## 10. Design system

Decision D-016 (supersedes D-001): **minimal, near-black, one emerald accent.** Big numbers,
thin dividers, almost no cards, one focus per screen. The UI reference is the approved mockup
(Today + Progress); a friend's reference suggestions may refine it. Because the accent is the only
colour, it keeps its meaning: active, done, now.

### 10.1 Tokens (single source in `ui/core/theme/tokens.dart`)

| Token | Dark | Light |
|-------|------|-------|
| background | `#0A0A0A` | `#FAFAFA` |
| surface | `#131316` | `#FFFFFF` |
| line (hairline) | `#1E1E22` | `#E6E6EA` |
| textPrimary | `#F5F5F5` | `#111114` |
| textSecondary | `#8A8A90` | `#5C5C66` |
| textDisabled (completed/inactive, decorative only) | `#6D6D73` | `#8A8A92` |
| accent (emerald) | `#34D399` | `#047857` |
| onAccent | `#04261A` | `#FFFFFF` |
| accentSoft / accentLine ("now" panel) | `#0F1F18` / `#1B4D3A` | `#ECFDF5` / `#A7F3D0` |
| danger | `#F87171` | `#B91C1C` |

Pillars are not colour-coded (one accent only); they are shown by label and icon.

- **Spacing:** 4-pt scale (4, 8, 12, 16, 24, 32, 48).
- **Radius:** 12 (controls), 20 (panels), 28 (sheets).
- **Typography:** system font for now with tabular figures for all numbers (scores, P&L, money);
  scale 12/14/16/20/24/32/56. Inter is added once its font file is bundled (D-017).
- **Motion:** 150 ms (micro), 250 ms (progress), ease-out; skipped under reduce-motion.
- **Haptics:** light impact on habit tick, success on completing the day.

Every text/background pair is checked against WCAG AA (4.5:1) in `test/ui/theme_test.dart`.

### 10.2 Core components

Built in Phase 0 (`ui/core/widgets/`): `BigNumber`, `FocusPanel`, `SectionLabel`, `ListRow`,
`CheckCircle` (20 dp circle, 48 dp tap target, haptic), `ThinProgress`, `EmptyState`, `ErrorState`.
Added when a screen needs them: `ScheduleTimeline`, `BarChart14` (fl_chart), `NumberField`,
`AscendSheet`, and the AI card for Phase 5. Each has widget tests, and goldens in light/dark at
normal and 200 % text.

### 10.3 Navigation

Five tabs: **Today · Progress · Coach · Journal · Profile**. Pillar detail screens open from
Progress or from Today cards — never more tabs.

---

## 11. Performance engineering

How the budgets in §2 are met, not just stated:

- **Database off the UI thread:** Drift runs in a background isolate; UI only receives results.
- **Narrow streams:** every `watch()` query is bounded by a date range (e.g. today, this week,
  last 90 days). No screen watches a whole table.
- **Aggregation in SQL**, not Dart loops, for stats over long ranges (`COUNT`, `SUM`, `GROUP BY day`).
  Pure Dart use cases receive already-aggregated rows.
- **Indexes** for every UI-path filter (§5.2), verified with `EXPLAIN QUERY PLAN` in a test helper.
- **Minimal rebuilds:** granular `Obx`, `const` constructors, `ListView.builder` / slivers for
  lists, `RepaintBoundary` around charts and the score ring.
- **Charts:** downsample long series (> 120 points) before passing to `fl_chart`.
- **Images:** compressed on save, decoded with `cacheWidth`/`cacheHeight`, thumbnails for grids.
- **Startup:** only DB open + key fetch + first query before first frame; everything else
  (notifications setup, sync, legacy import check) deferred until after first frame.
- **Release build:** `--obfuscate --split-debug-info`, R8 shrinking, `--split-per-abi`,
  tree-shaken icons, bundled font subset.
- **Verification:** each phase ends with a profile-mode run (DevTools performance + memory) on
  a seeded database with 3 years of synthetic data (`tool/seed_large.dart`). Results recorded
  in ROADMAP.md.

---

## 12. Testing strategy

| Level | Tool | What | Where |
|-------|------|------|-------|
| Unit — domain | `test` | Scores, streaks, trading stats, budget maths, day-boundary logic | `test/domain/` |
| Unit — data | `test` + `NativeDatabase.memory()` | Repositories, DAOs, mappings, legacy import, sync | `test/data/` |
| Migration | `drift_dev` generated verifier | Every schema version upgrade path | `test/data/migrations/` |
| Controller | `test` + fake repositories | State transitions, error handling | `test/ui/` |
| Widget | `flutter_test` | Every screen + interactions; empty/error states | `test/ui/` |
| Golden | `flutter_test` goldens | Core components, light/dark, 200 % text | `test/goldens/` |
| Integration | `integration_test` on emulator | Critical flows end to end | `integration_test/` |
| Backend | pytest | Auth, scoping, budget, prompts (faked LLM) | `backend/tests/` |

Rules: tests use the injectable `Clock`; no test depends on the real date. No test hits the
network or a real LLM. Failing tests are fixed, never skipped or deleted to go green.

---

## 13. Tooling, CI and release

- **Git** from Phase 0: `main` always green; one branch per roadmap task (`feat/today-priorities`);
  conventional commit messages.
- **Code generation:** `build_runner` for Drift. Generated files (`*.g.dart`) are git-ignored and CI runs codegen, keeping diffs readable. After cloning:
  `dart run build_runner build`. (D-009.)
- **CI (GitHub Actions)** on every push/PR: format check → analyze → codegen → tests with coverage
  gate → build release APK. Backend job: ruff → mypy → pytest.
- **Versioning:** `MAJOR.MINOR.PATCH+build`; each phase completion bumps MINOR.
- **Release:** signed APK/AAB with a keystore stored outside the repo; sideloaded to your phone
  (no Play Store needed for a personal app). Optional Play internal testing track later.
- **Environment config:** `--dart-define-from-file=env/dev.json` for backend URL etc. No secrets
  in the app at all; `env/*.json` with real values is git-ignored.

---

## 14. Observability

- **Logging:** `logging` package with levels; debug logs only in debug builds; redaction of
  content fields.
- **Crash reporting:** Firebase Crashlytics (Phase 1), configured to send **no** user content —
  only stack traces, app version, device model. Can be disabled in settings.
- **Backend:** structured JSON logs, request IDs, token/cost per request, no prompt bodies in logs.

---

## 15. Feature specifications by pillar

Each spec lists what ships in which phase. Acceptance criteria live in ROADMAP.md.

### 15.1 Today (Phase 1; AI briefing Phase 5)

- Greeting with name and date; **Day N** of Project 2027 (from start date 10 Dec 2026).
- **Day type** (Work / Light / Recovery): defaults by weekday (Sat = Light for working Saturdays,
  Sun = Recovery), overridable per day in one tap.
- **Schedule timeline** for the day type, highlighting the current block; editable templates in Profile.
- **Three priorities**: add, tick, delete; unfinished ones from yesterday offered (not auto-copied).
- **Habit checklist**: one tap to tick, haptic feedback, grouped by pillar.
- **Daily score ring**: (habits done + priorities done) / (habits + priorities). Explained on tap.
- **Evening check-in card**: wake time, mood (1–5), energy (1–5), what went well, biggest
  challenge, tomorrow's improvement. Local reminder at a configurable time.
- Placeholders for workout card (Phase 2), learning target (Phase 3), trading plan (Phase 3),
  spending summary (Phase 4), AI briefing (Phase 5) — hidden until their phase ships, never fake.

### 15.2 Progress (Phase 1, expanded each phase)

- Six pillar cards with 7-day and 30-day completion of habits linked to that pillar.
- 30-day mission bar; milestone countdowns (8 Jan 2027, 31 Dec 2027).
- Streaks per habit; 14/30/90-day score chart; heatmap calendar.
- Weekly scorecard (weeks start on start-date weekday so reviews land Wednesday): gym 4,
  learning 5, reading daily, sleep, trading rules, nutrition, spending recorded.

### 15.3 Body (Phase 2; Health Connect Phase 6)

Workout programmes (upper/lower split to start), exercise library, logging sets/reps/weight/rest
with rest timer, personal records, history, consistency calendar; body weight, waist and other
measurements with charts; protein and water quick-add; sleep log; progress photos (encrypted
storage, never in gallery).

### 15.4 Mind (Phase 2)

Habit streaks and consistency trends; mood tracking; focus sessions (Pomodoro-style timer);
breathing exercise; gratitude and free journal; weekly reflection prompt. Missed days are shown
as information, with a "what will I do differently" prompt, never as a failure.

### 15.5 Career (Phase 3)

Learning roadmap (Frontend: Flutter + Angular; Backend: Spring Boot/Java/REST/MySQL/auth;
AI: Python/FastAPI/LLMs/RAG/agents) as a checklist tree; learning sessions with duration and
topic; weekly hours; coding practice log; projects with GitHub links and status; resume/portfolio
checklist; interview prep question bank with self-rating.

### 15.6 Trading (Phase 3)

Prop accounts (firm, size, phase, profit target, daily/max drawdown, status, payouts); trade
journal (instrument, session, timeframe, setup, direction, entry/SL/TP/exit, size, risk %, R:R,
result in R and currency, reason, emotional state, rules followed, before/after screenshots);
personal trading rules with per-trade checks; drawdown warnings computed from account rules.
Analytics (pure functions, tested against hand-computed fixtures): win rate, average R:R, profit
factor, net R, max drawdown, by session/setup/account, rule-violation cost.

### 15.7 Finance (Phase 4)

Income, expenses with categories (quick-add from Today), monthly budgets, credit cards with due
dates, loans and EMIs with schedules, debt payoff tracker (snowball vs avalanche comparison —
pure maths), savings goals, emergency fund target, upcoming payments with local reminders,
net worth snapshots. All amounts in integer paise.

### 15.8 Life (Phase 4)

Personal milestones, relationship goals, experiences and trips, communication/confidence
challenges, books and reading notes, important dates with reminders, monthly reflections,
yearly achievements.

### 15.9 Journal tab (Phase 1 basic, Phase 2 full)

Unified timeline of check-ins and journal entries; filter by kind and pillar; search
(SQLite FTS5 over decrypted local text).

### 15.10 Profile tab (Phase 1)

Name, start/milestone dates, habits editor (add, rename, pillar, build/avoid, archive),
schedule template editor per day type, reminders, app lock settings, theme, export data,
(Phase 4.5) backup & sync, (Phase 5) AI settings: on/off, consents per category, usage and budget.

---

## 16. Risks and mitigations

| Risk | Impact | Mitigation |
|------|--------|-----------|
| Scope is very large for one person alongside a job, gym and trading | Burnout, abandoned app | Strict phases; each phase ends in something you use daily. Phase 1 is deliberately small. |
| GetX maintenance pace / community debate | Upgrades harder | Guardrails in §4.3 keep GetX at the UI edge; domain and data layers have zero GetX imports, so a swap only touches controllers and bindings. |
| SQLCipher adds build complexity | Delayed Phase 1 | Done in Phase 0 spike before any feature work. |
| Sync bugs corrupt data | Data loss | Device is source of truth; sync is additive and idempotent; export-before-sync; restore tested end to end. |
| AI costs creep | Bills | Backend hard budget + provider limit + summaries over raw history. |
| AI gives harmful advice on health/money/trading | Harm | System prompts with boundaries, scoped context, refusal tests. |
| Spending more time building the app than living the plan | Defeats the purpose | Build sessions are the "personal project" slot in the timetable, not extra hours. |

---

## 17. Glossary

- **Day type** — Work, Light (working Saturday) or Recovery (Sunday); selects a schedule template.
- **Outbox** — local queue of changed rows waiting to sync.
- **RLS** — Postgres Row Level Security: the database itself enforces that you only see your rows.
- **Scope** — the slice of personal data an AI request is allowed to read.
- **R / R:R** — risk unit of a trade / reward-to-risk ratio.
