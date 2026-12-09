# Phase 1 seed reference

Defaults carried over from the pre-plan draft (task 1.1 re-implements them on the Phase 1 schema).

## Habits (7, in order)

| # | Habit | Pillar |
|---|-------|--------|
| 1 | Woke up on schedule | Body |
| 2 | Workout or recovery done | Body |
| 3 | Nutrition and hydration targets | Body |
| 4 | Focused technical learning | Career |
| 5 | Followed trading rules (or no-trade) | Trading |
| 6 | Read and daily review | Life |
| 7 | In bed on schedule | Body |

## Schedule templates (minutes from midnight)

**Work day:** 5:45 wake · 6:00-7:15 gym · 7:15-8:30 shower, breakfast, prep · 8:30-9:00 commute ·
9:30-18:45 office (trading checks on breaks) · 19:15-19:45 return home · 19:45-20:30 dinner and
time with girlfriend · 20:30-21:30 full-stack + AI learning · 21:30-22:00 reading, review, prepare
tomorrow · 22:15 sleep.

**Light day (working Saturday):** 5:45 wake · 7:00-7:20 walk · 9:30-18:45 office · 19:45-21:00
quality time · 21:00-21:30 review expenses · 22:15 sleep.

**Recovery day (Sunday):** 7:00 wake · 7:30-8:10 morning walk · 10:00-11:30 weekly meal prep ·
11:30-12:30 clean room · 15:00-16:00 personal project · 18:00-19:00 weekly review · 22:15 sleep.

## Legacy tracker import

The first tracker stored `days` (checkmarks by index, notes) and `body` in shared_preferences.
Its 9 checkmarks map to the 7 habits above by dropping legacy positions 3 and 4 and keeping the
rest in order. Notes map: wake-up time, biggest challenge, tomorrow's improvement to check-in fields.
