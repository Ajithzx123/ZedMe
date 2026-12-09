# ASCEND — Decision Log

Each entry records a choice, the alternatives considered, and why. Add new entries at the end;
never rewrite old ones — supersede them with a new entry instead.

Format: **ID · Title** — Status (Accepted / Superseded by D-xxx) · Date

---

### D-001 · Visual design: Hybrid
Superseded by D-016 · 2026-12-09

- **Chosen:** Minimal Apple-inspired graphite UI; subtle AI glow only on AI and progress elements.
- **Alternatives:** Pure minimal; full futuristic.
- **Why:** Calm, readable daily use; the glow keeps meaning because it's rare. Full futuristic
  styling gets noisy on a screen opened twice a day for a year.

### D-002 · State management and DI: GetX
Accepted · 2026-12-09

- **Chosen:** GetX for reactive state, dependency injection and routing.
- **Alternatives:** Riverpod, Bloc, Provider + ChangeNotifier (the architecture skill's default).
- **Why:** Your stated choice in the ASCEND spec, and a stack you use. Risks (maintenance pace,
  hidden globals, hard-to-test code when misused) are contained by the guardrails in PLAN §4.3:
  GetX lives only in controllers, bindings and views; domain and data layers never import it.
  Switching later would only touch the UI layer.

### D-003 · Local database: Drift + SQLCipher
Accepted · 2026-12-09

- **Chosen:** Drift on SQLite, encrypted with SQLCipher; key in Android Keystore.
- **Alternatives:** Hive, Isar, ObjectBox, plain sqflite.
- **Why:** Stats across dates and categories need relational queries and indexes; Drift adds type
  safety, reactive streams, background isolates and tested migrations. SQLCipher gives
  whole-database encryption for sensitive records.

### D-004 · Storage: Hybrid (local-first + encrypted cloud backup)
Accepted · 2026-12-09

- **Chosen:** Device is the source of truth; Supabase holds a backup (Phase 4.5); sensitive text
  end-to-end encrypted.
- **Alternatives:** Local only; cloud-first.
- **Why:** Works offline every day; survives a lost phone; the cloud never sees journal plaintext.

### D-005 · AI coach behaviour: proactive + on demand
Accepted · 2026-12-09

- **Chosen:** Morning briefing, evening reflection, weekly/monthly reports, plus free chat.
- **Why:** Proactive nudges drive consistency; chat covers ad-hoc questions. Briefings are generated
  when the app is opened, not on a timer, so unused briefings cost nothing.

### D-006 · AI interaction: text, then voice and photos
Accepted · 2026-12-09

- **Chosen:** Text in Phase 5; voice and photos in Phase 6.
- **Why:** Spec recommendation. Text first proves value and cost before adding heavier inputs.

### D-007 · Platform: Android first; no web target
Accepted · 2026-12-09

- **Chosen:** Android is the only product target. iOS evaluated in Phase 6. Web removed as a target.
- **Why:** SQLCipher encryption, biometrics, Keystore, Health Connect and local notifications are
  native features; a web build would need a different, unencrypted storage path and would weaken
  the privacy guarantees. Development and testing run on an Android emulator or your phone.

### D-008 · Rebuild in the existing project folder
Accepted · 2026-12-09

- **Chosen:** Turn `D:\projects\personal\project2027` into ASCEND; the first tracker's data is
  imported once.
- **Why:** Keeps any data already entered; avoids two half-apps.

### D-009 · Generated code is not committed
Accepted · 2026-12-09

- **Chosen:** `*.g.dart` and `*.freezed.dart` are git-ignored; CI and developers run `build_runner`.
- **Why:** Readable diffs and no merge conflicts in generated files.

### D-010 · IDs: UUID v7, not autoincrement
Accepted · 2026-12-09

- **Chosen:** Every row has a device-generated UUID v7 primary key, plus created/updated/deleted
  timestamps and a sync state.
- **Why:** Rows created offline must sync without ID collisions. Soft deletes are needed so
  deletions propagate. Adding this later would mean migrating every table, so it is done now.
  (The draft data layer written before this plan used autoincrement IDs and is being reworked.)

### D-011 · Money and prices are never floating point
Accepted · 2026-12-09

- **Chosen:** Money as integer paise; trade prices as decimal strings parsed with `decimal`.
- **Why:** Floating point produces rounding errors in budgets and P&L.

### D-012 · Backend scope: AI and scheduled jobs only
Accepted · 2026-12-09

- **Chosen:** FastAPI handles AI orchestration, budgets and scheduled reviews. Plain data sync goes
  device → Supabase directly under RLS.
- **Alternatives:** Route all data through FastAPI.
- **Why:** Fewer moving parts and less latency; RLS already enforces access.

### D-013 · AI model and pricing deferred to Phase 5
Accepted · 2026-12-09

- **Chosen:** No model is locked now. Provider: OpenAI Responses API behind an interface.
  Model(s) chosen at Phase 5 start from the official pricing page; initial budget ₹500/month.
- **Why:** Model names and prices change; the pricing figures in the original spec could not be
  verified at planning time.

### D-014 · Reminders use local notifications; FCM only for server pushes
Accepted · 2026-12-09

- **Chosen:** `flutter_local_notifications` for habit/check-in/payment reminders; FCM only for
  backend-generated weekly/monthly reports.
- **Why:** Reminders must work offline and without a server.

### D-015 · No freezed: plain immutable Dart classes
Accepted · 2026-12-09

- **Chosen:** Domain models are hand-written `@immutable` classes with value equality.
- **Alternatives:** `freezed`.
- **Why:** The current `freezed` 3.x cannot be installed alongside `drift_dev` (their analyzer
  requirements conflict) and the only compatible `freezed` is a pre-release. A production app
  shouldn't build on a pre-release code generator. Revisit when both support the same analyzer.
  Supersedes the `freezed` references in the original PLAN.

### D-016 · Visual design: minimal, one emerald accent (supersedes D-001)
Accepted · 2026-12-09

- **Chosen:** Near-black / near-white base, one emerald accent, big numbers, thin dividers, almost
  no cards, one focus per screen. Pillars are not colour-coded.
- **Why:** Chosen after reviewing mockups of the hybrid design: the simpler direction suits a
  screen opened twice a day. Light theme follows from the same tokens.

### D-017 · System font until Inter is bundled
Accepted · 2026-12-09

- **Chosen:** Use the platform font (Roboto on Android) with tabular figures for now.
- **Why:** Bundling Inter means adding the font file to the repo, which should be a deliberate,
  licensed download rather than something fetched silently. To adopt Inter: add the `.ttf`
  files under `assets/fonts/`, declare them in `pubspec.yaml`, set `fontFamily` in the theme.

### D-018 · SQLCipher via the sqlite3 build hook
Accepted · 2026-12-09

- **Chosen:** `hooks.user_defines.sqlite3.source: sqlcipher` in `pubspec.yaml`; the key is applied
  in the drift `setup` callback, and the app refuses to open if the linked library is not SQLCipher.
- **Alternatives:** `sqlcipher_flutter_libs` (now end-of-life).
- **Why:** It is the supported path in `sqlite3` 3.x. The refusal check guarantees data is never
  silently written unencrypted.

### D-019 · Web only as a development preview
Accepted · 2026-12-09

- **Clarifies D-007:** the web platform files remain so the UI can be previewed in a browser during
  development. The database and security features are not available there and it is not shipped.
