# Sprint 7 — Gameplay feel

## Changes

- Ordinary yearly storylets now have age-based spacing, preserved in saves. High-repeat work and health stories have longer gaps. Urgent health warnings and financial recovery retain shorter intervals.
- Promotion and work-setback choices change career progress and workload. Burnout choices no longer award recurring cash without an earnings source.
- Added a freelance contract versus caregiving decision and a practical mentoring decision for experienced trades and care-service workers. Career and family systems own the resulting changes.
- Household debt follow-ups can arrive the next year. The opening requires substantial debt and financial stress of at least 30.
- Added a hybrid playtest policy that pursues trades or freelance work through player actions.

## Evidence

The iOS unit suite passed 457 tests across 28 suites. Tests cover spacing expiry and save compatibility, career and care consequences, and debt follow-up timing.

The 240-life seeded cohort completed and its replay sample matched. Both new hybrid events appeared. The cohort reached 28 promotion, 4 debt and 21 retirement openings, with 28, 2 and 16 follow-ups.

For the original 84-life subset, repeated event occurrences fell from 1,615 to 846. Presented events fell from 4,144 to 3,505. The expanded domain content pack and changed trajectories also affect these counts, so the difference cannot be attributed to spacing alone. Repeat counts include intentional recurrence.

The final workspace run also completed 45 lives in the disk-replay gate. Forty-four reached the 20-year save point and all 44 continuations matched. One life ended before the save point.

The feature audit passed 18 checks. The three-run host performance gate passed against the recorded baseline on the final run. Yearly tick median p95 was 0.375 ms. Earlier runs flagged JSON save/load latency, so payload size and run-to-run variation still merit monitoring.

## Remaining work

Manual full-life sessions still need to assess whether choices feel consequential, whether the longer gaps create dull stretches, and whether a life fits the 30–45 minute target. Review event-level repetitions and avoid tuning from a single seed.
