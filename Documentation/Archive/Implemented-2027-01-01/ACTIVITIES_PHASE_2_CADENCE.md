# Activities Phase 2 — adaptive cadence pilot

Date: 2026-12-30. Implemented; focused feature, iOS, seeded replay and host performance verification passed.

## Rules

- Exercise and Pursue a hobby are practice profiles, each with a seeded 1–4
  session capacity. The window is determined at first committed use from
  wellbeing, burnout, and (fitness) athletic talent plus a bounded seeded
  roll. Future stat changes do not reroll the window. Capacity is not displayed.
- Rest and Quiet night are experience profiles: one ordinary use each per age.
  Existing eligibility rules, including Quiet night's life stages, still apply.
- Practice positive reward weights are 100%, 60–85%, 25–55%, and 0–30%.
  The fourth session may have little or no immediate benefit; stop when desired.
  Actual effects also depend on existing stat saturation and talent modifiers.
- All four opted-in actions share per-age positive generic ceilings: 14 health,
  14 fun, 5 looks, 3 love. These are internal starting balance values, not UI
  promises. Record accepted deltas after canonical clamping; stat losses do
  not replenish allowances. Negative effects and costs are never discounted.
- Repeating a practice action does not repeatedly award its influence,
  personality impulse or talent-use count, or refresh its decision signal.
  Independent domain, social, event and medical effects are not globally
  capped; nonpilot actions retain their established behavior.
- During health recovery, exercise and rest use the existing emergency
  allowance and generic rewards, without spending the pilot reward ledger.
  Emergency uses still count in canonical action usage and do not create a
  fresh ordinary practice window after recovery.
- Both canonical action and Activities entry points read the same state.
  Fresh / Productive / Slowing down / Enough for this year are qualitative
  status labels. Locked actions retain their authoritative reason; previews
  do not consume a roll and outcomes explain exhaustion or slowing.
- Save schema v62 adds an optional age-keyed ledger holding only resolved
  practice capacity and accepted shared rewards. Missing records with any
  current-age historical pilot use defer the shared grant until next age.
  No migration grants or RNG draws. The old ledger is discarded at Age Up.

## Scope and architectural boundary

The policy is an opt-in registry in `LifeSystems.swift`, not a parallel
activity simulation. `InstantActionCoordinator` commits the window, RNG,
effect settlement and ledger atomically; `LifeSimulator` applies the same
read-only eligibility semantics to both screens. Existing action use records
remain the source of per-action attempt counts. No new per-year domain
adapter or workload scan is required.

No durable skills, adult hobby projects, expanded crimes, side-income changes
or career-offer generation were introduced. Those remain later phases. The
pilot is intentionally small: the shared ceilings do not currently include
other actions such as social visits or professional care.

## Verification

- Production-code feature audit: 28 passed, 0 failed.
- 64 paired readiness fixtures covered capacity 1–4. Mean fitness window
  was 1.16 for low readiness and 3.48 for high readiness.
- 64 same-seed balance fixtures at age 45, moderate wellbeing and fun,
  compared one exercise and hobby use, maximum practice repeats, and cycling
  all four activities. No policy exceeded the generic pilot ceilings.
  Results are means, not player-facing recipes:

  | Strategy | Committed taps | Health gain | Fun gain | Looks gain |
  |---|---:|---:|---:|---:|
  | Ordinary | 2.00 | 8.23 | 8.06 | 2.61 |
  | Repeat practice | 4.73 | 12.77 | 12.95 | 3.47 |
  | Category switching | 6.30 | 14.00 | 13.97 | 3.48 |

  Two ordinary actions delivered over half the maximum aggregate health and
  fun benefit, with under one third of the clicks. Mastery and multi-year
  skill outcomes cannot be evaluated until the durable practice phase.
- Same-seed natural playtest: 240/240 completed lives, matching replay,
  all existing connected story openings and follow-ups observed.
- iOS focused simulator tests: four new cadence unit tests and one
  preview/feedback UI test passed. Six existing focused regression tests
  also passed (recovery, original repeat limits, preview, replay, repeatable
  income and committed feedback). The app and test targets compiled.
- Three-run Release host performance gate passed, including comparison to
  the recorded baseline. Median p95: action 0.115 ms, year 0.203 ms,
  persistence enqueue 0.0058 ms, JSON save 2.252 ms and load 1.342 ms.
  Initial concurrent simulator run passed absolute budgets but flagged save/load
  relative baseline regressions; the isolated rerun passed every baseline
  threshold. The baseline was not rewritten.
- Full unit/UI suite and physical-device accessibility and human balance
  review are not yet verified. Existing Swift actor-isolation warnings remain.
