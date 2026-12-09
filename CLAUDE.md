# ASCEND — rules for every session

ASCEND is a private, offline-first, AI-assisted personal growth app (Flutter, Android first).
Six pillars: Body, Mind, Career, Trading, Finance, Life.

**Read before working:** [docs/PLAN.md](docs/PLAN.md) (how + why), [docs/ROADMAP.md](docs/ROADMAP.md)
(what's next, acceptance criteria), [docs/DECISIONS.md](docs/DECISIONS.md) (choices already made —
do not re-litigate; add a new entry to change one).

## Workflow

- Work only on the next unfinished ROADMAP task unless told otherwise. Update its status when done.
- A task is done only when it meets the Definition of Done (PLAN §2): spec met, `flutter analyze`
  zero issues, `dart format` clean, tests written and passing, offline/empty/error states handled,
  light + dark + 200 % text checked.
- Record any new technical choice in DECISIONS.md before or with the code.
- Never skip, delete or weaken a failing test to get green. Fix the cause.

## Architecture (PLAN §4)

- Layers: `ui/` (views + GetX controllers) → `domain/` (immutable plain-Dart models, pure use cases) →
  `data/` (repositories, services, Drift). Dependencies point inward only.
- Views: no business logic, no repository/DB calls. Use the smallest possible `Obx`.
- Controllers: created by route bindings; receive repositories via constructor; no `Get.context`.
- Domain and data layers never import GetX or Flutter widgets. Repositories return domain models,
  never Drift rows or JSON maps.
- Below controllers, use constructor injection only (no `Get.find`).
- All "today" logic goes through the injectable `Clock`. Days are `yyyy-MM-dd` strings; a day ends
  at the configurable boundary hour (default 3 AM).

## Data (PLAN §5)

- Every table: UUID v7 `id`, `created_at`, `updated_at`, `deleted_at`, `sync_state`. No autoincrement IDs.
- Money = integer paise. Trade prices = decimal strings. Never `double` for money.
- Every UI-path `WHERE` column is indexed. Streams are bounded by date range.
- Schema change ⇒ bump `schemaVersion`, dump schema to `drift_schemas/`, write migration + test.
  Never edit a released migration.

## Security & privacy (PLAN §6)

- No secrets or API keys in the app, ever. LLM keys live only in the backend.
- Database is SQLCipher-encrypted; key in secure storage. No logging of record content.
- AI is optional, receives only scoped and consented context, and never changes data without approval.
- No shame-based copy. No fake or placeholder numbers shown as real progress.

## Performance budgets (PLAN §2, §11)

Cold start < 1.5 s · habit tick < 50 ms · frames < 16 ms · UI-path queries < 10 ms with 3 years of
data. Profile-mode check required for any screen with lists or charts.

## Commands

```powershell
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
dart format --set-exit-if-changed .
flutter test --coverage
flutter run            # Android emulator or device
```
