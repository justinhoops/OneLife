# Simulation quality and optimization plan

## Direction

OneLife belongs to the life-simulation genre. Keep its own identity through causal consequences, personality, relationships, and player-defined success. Learn from BitLife’s breadth, concise interactions, and annual rhythm. Author original scenarios, dialogue, UI, and balancing rules. The static APK review provides evidence of named systems and selected call sites, and does not establish BitLife’s runtime performance or exact formulas.

## Phase 0 — Restore a trustworthy baseline

1. Repair `Scripts/run_core_probe.sh` source coverage for current production dependencies, including LawEnforcementState and PoliticsCareerSystem. Update `CoreRuntimeProbe.satisfy` for the newly added action requirements using valid fixtures.
2. Run the optimized probe and unit suite. Record commit, machine, sample sizes, p50/p95/p99/max, and failures. Separate quiet ticks, event ticks, and recovery or mortality ticks.
3. Keep existing budgets in `CORE_PERFORMANCE_BUDGETS.md` as initial gates. Collect physical-device Release traces before claiming device performance.

The July performance document records earlier host results. On this review the current probe failed to compile due to missing source files and an incomplete requirement switch, so those figures are historical.

## Phase 1 — Fix event eligibility

- Separate hard eligibility from soft selection weight. Reject ineligible events before applying stage bonuses, talent modifiers, and anti-repeat rules. Keep intentionally weight-only events explicit.
- Preserve zero weights through repeat penalties. Review bundled events and secondary-event selection too.
- Test the full selection path, including `move-in-question` without a partner or sufficient bond, `first-rent-scare` with high cash, and `promotion-or-plateau` without eligible employment.
- Run seeded selection sweeps across stages and repeat histories. Acceptance requires zero ineligible events and stable replay.

## Phase 2 — Make NPC hibernation precise

- Separate partner drift activation from cast activation. A player with an active friend or boss must receive relevant cast processing without a romantic partner.
- Retain dormant NPC catch-up on interaction. Bound catch-up work and preserve deterministic per-person seeds.
- Replace redundant directory scans in ID lookup and update with dictionary access where key invariants allow it. Avoid sorting the entire directory for operations that need only an unordered traversal.
- Test partnerless active cast, dormant cast, reactivation, save migration, stable ordering, and identical seeded replay. Benchmark small and large synthetic casts and record scaling.

## Phase 3 — Thin the yearly orchestrator

- Move direct domain calculations and cross-domain writes out of `LifeSimulator.ageUp` into owning systems and typed consequence handlers.
- Preserve explicit ordering for education transitions, career income, finance settlement, asset receipts, health, social responses, and mortality. Keep UI composition after resolution.
- Add tick-order and conservation tests for taxes, mortgage payments, medical debt, recovery, and terminal outcomes. Avoid a generic dispatcher that hides ordering.
- Keep `LifeSimulator` responsible for sequencing and commits. Review each new cross-domain write against the Rule of Two.

## Phase 4 — Measure and optimize hot paths

- Instrument event selection, cast resolution, finance/assets, and state normalization under the existing yearly signpost. Measure before changing algorithms.
- Cache immutable registry indexes and prefilter stage-relevant candidates when traces justify it. Preserve deterministic selection order and random-stream consumption.
- Verify persistence coalescing and main-thread enqueue cost. Measure JSON size and memory over long lives.
- Gate against existing budgets, with at least 100 measured repetitions after warm-up. Compare identical seeded workloads and report regressions. Validate UI responsiveness on a supported physical device.

## Phase 5 — Expand original content

- Build small authored packs around existing domain signals such as promotion versus caregiving, debt versus household trust, and retirement versus identity.
- Give each storylet explicit eligibility, up to three choices, bounded consequences, cooldowns, and a clear domain owner.
- Playtest diverse seeded lives. Check event repetition, meaningful tradeoffs, viable hybrid paths, two-second status readability, and the existing 30–45 minute complete-life target.
- Expand only after correctness and performance gates pass. Use original writing and mechanics tuned to OneLife’s identity.

## Delivery order

Ship Phase 0 and Phase 1 first, then Phase 2. Refactor the yearly boundary in small behavior-preserving slices. Profile before optimizing further. Content authoring can be drafted independently, with integration after the correctness gates.

## Scope

This is a plan. Gameplay behavior, existing saves, and UI are unchanged until the relevant phase is implemented and tested.

## First sprint results

- Restored the optimized host probe for current production sources and action requirements. It validates and measures 115 registered actions and explicitly excludes 67 contextual-only actions from that path.
- Fixed zero-weight event resurrection through stage bonuses and repeat weighting.
- Split cast activation from partner activation and normalized NPC directory keys on load for direct identity lookup and updates.
- Added regression tests for eligibility, partnerless cast hibernation and reactivation, and legacy directory round trips.
- Host Release probe passed with 11,500 action samples and 250 yearly samples. Action p95 was 0.511 ms and yearly p95 was 1.033 ms. These are host measurements with benchmark persistence, not physical-device results.
- The iOS unit suite ran 431 tests with eight failures. A separate pre-sprint checkout reproduced the same eight failures across 428 tests. All three new tests passed. Existing failures remain open for separate triage.


## Implementation evidence

See [Phase 4 performance](PHASE_4_PERFORMANCE.md) and [Phase 5 story arcs](../Archive/Implemented-2027-01-01/PHASE_5_STORY_ARCS.md) for implemented scope, measured results and remaining device and playtest evidence.

## Phase 6 — Natural full-life playtesting

See [Phase 6 seeded playtest](PHASE_6_SEEDED_PLAYTEST.md) for cohort tooling, natural exposure findings, eligibility fixes and remaining human checks.

## Phase 7 — Event expansion and delivery

See [the first event batch](PHASE_7_EVENT_EXPANSION.md) for the domain pack, validation and remaining connected-arc work.
