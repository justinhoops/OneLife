# Activities Phase 4 — consequential activities

Date: 2026-12-30. Implemented in the existing crime and household-finance
owners. Scope follows Phase D of the activity cadence implementation plan.

## Independent crime

- Existing starter operations share one annual commitment window. A character
  can attempt at most three different independent operations per age and each
  operation can still be attempted only once per age. Do not expose a fixed
  numeric yield or attempt counter to the player.
- The crime owner checks access, age, funds, recovery, incarceration, legal
  restrictions and pending decisions before consuming randomness. Typed
  requests, direct simulator calls and the owner use the same availability.
- A failed attempt is committed, not rejected. Existing proficiency, exposure,
  heat, notoriety, costs, injuries, legal cases and family reactions continue
  through their existing resolution pipeline. No new risk or payout formulas.
- The crime detail displays the actual lock reason and no longer describes a
  blocked operation as available. Organized-crime plans, gang management and
  prison commands retain their existing separate career contracts.

## Extra paid work

- Side hustle, extra shifts and overtime share two commitments per age;
  overtime remains individually once per age. The second commitment receives
  a bounded diminishing gross-income roll. Costs and pressure aren't scaled
  down; the second commitment does not grant extra generic reputation.
- Side work never hires the character or replaces their main employment.
  Adults in the existing eligible stages can complete side work while
  studying or holding a job. The legacy extra-shift/financial-recovery
  employment behavior is retained; overtime still requires employment and
  retains its existing workplace progression, burnout and workload.
- A side-work record tracks completed gigs, active years and bounded
  proficiency. Experience modestly increases potential earnings without
  opening more yearly commitments. The category shows qualitative experience
  and paid history, not a guaranteed payout. Existing cash credit, withholding
  and annual tax reconciliation are authoritative.
- All three actions are available through the same canonical IDs; employed
  players can access overtime from Side income as well as Career.
  Health recovery, incarceration and pending moments block optional work;
  the existing financial recovery work-shift route remains eligible when
  time remains.

## Persistence

Save schema v64 adds an optional record to EconomyState. A v63 save retains
existing action counts, criminal operation timestamps, earnings, withholding
and RNG; it receives no second annual allowance or fabricated side-work
history. Both windows derive from existing current-age action/operation
records; there is no new yearly adapter, counter reset or inactive-domain
scan.

## Verification

Production host audit: 35/35 passed, including 64 seeds (192 independent
attempts, 80 committed failures), 32 seeded side-work fixtures, year settlement,
shared limits, deterministic replay, midyear save round-trip and legacy
migration. Tests exercise constructed prerequisites, not a human balance pass.

Focused iOS simulation: 10/10 passed (eight unit tests and two UI flows),
including the new side-income record and exhaustion presentation, existing
crime navigation, existing income replay, and recovery regression. Existing
Swift actor-isolation warnings remain outside this slice.

Whole-life seeded playtest: 240/240 lives completed with matching same-version
replay and all existing authored and connected story opening/follow-up gates.

Three-run Release host performance gate: isolated rerun passed all absolute
and recorded-baseline thresholds (median p95 action 0.119 ms, year 0.202 ms,
save enqueue 0.005 ms, JSON save 2.240 ms and load 1.299 ms). The initial
concurrent run failed relative save/load thresholds; the baseline was not
changed and the clean rerun passed. Full suite, human balance, accessibility
and physical-device release review remain separate release gates.

## Deferred

Phase 5: persisted, bounded opportunity discovery driven by relevant owner
history, accept/decline and expiry without auto-replacing occupation.
Hobby musicians and adult recreational athletes still need their own durable
owner progression before labels or tryouts can discover them. Organized crime
career commands are not rebalanced in this independent-activity slice.
