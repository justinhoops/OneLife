# Session: Founder E1 Foundation Implementation

**Date:** July 11, 2026  
**Status:** E1 v1 implemented; validation in progress
**Owner:** Systems Agent / COO handoff

## Goal

Deliver E1.1 and E1.2: establish a dedicated Founder state and yearly stage skeleton, then add the first registry-backed instant actions with reaction hooks. Preserve the four-domain scope and existing simulator mutation boundary.

## Tasks

- [x] Add Codable `FounderState` to CareerState and seed old venture and diamond saves.
- [x] Add stage-aware yearly progression, company pressure, failure, recovery, and exit.
- [x] Add six registry actions and route through the standard instant coordinator.
- [x] Expose compact read-only Founder metrics and action controls in Work.
- [x] Add Founder legacy text to Life Review.
- [ ] Verify seeded dashboard/console parity and tune through playtesting.

## Planned actions

`closeMajorDeal`, `aggressiveExpansion`, `keyHire`, `cultureReset`, `mediaSpotlight`, `pivotBusiness`.

## Constraints

- No new simulation domain.
- No view-side eligibility, effect, annual-result, or event logic.
- Reuse existing registries, action cache invalidation, seeded randomness, momentum, Fame, family, D4, and resilience seams where they exist.
- Keep the session temporary until implementation is verified.

## Verification

- [ ] Clean Debug and Release builds.
- [ ] Founder activation shows seeded state and at least one available action.
- [ ] A fixed seed replays identical state/history/outcomes.
- [ ] Founder action results render in the existing compact result surface.
- [ ] 20-year seeded dashboard and console scenarios remain equivalent.

## Completion block

**Implementation:** FounderState and FounderSystem are integrated with the existing venture/diamond career state, registry, yearly tick, Work screen, persistence decoding, and Life Review. Recovery and voluntary exit are registry-backed actions.

**Remaining:** Full suite/build verification, parity scenario, balance validation, and E1.3 Fame Web/narrative work.
