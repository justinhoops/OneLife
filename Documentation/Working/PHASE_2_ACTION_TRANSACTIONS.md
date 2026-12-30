# Phase 2 — Action transactions

## Changes

Registered instant actions resolve against a candidate `LifeState`. The coordinator assigns the candidate to live state only when the domain has not explicitly rejected the transition. The simulator records a readable failure when a domain rejects an action.

`ActionCashSettlement.domainOwned` keeps a cash amount available for previews and eligibility while delegating its application to the domain. Politics entry uses this setting. `PoliticsSystem` checks the entry requirements, pays the campaign cost once, then opens the office. The registry and payment use the same cost constant.

## Verification

- The feature audit passes all 18 checks, including the six politics capital boundaries.
- Politics unit tests cover entry cost, office creation, and rollback of a rejected candidate.
- The source inventory was regenerated and checked.
- The full iOS unit suite ran 433 tests with 8 issues, matching the initial audit's issue count. The existing issues remain open.
- A host Release probe measured action p95 at 0.202 ms and yearly tick p95 at 0.481 ms using 2,300 action samples and 50 yearly samples. Physical-device performance remains unmeasured.
- Tests that do not exercise persistence now use an in-memory store to avoid sharing the simulator's save file. Persistence-specific tests retain their explicit stores.

## Limits

Explicit rejection is currently implemented for politics entry. Other domain handlers may still return an empty result or intentionally resolve to a gameplay failure. Review those handlers individually before converting them to explicit rejection. A costly gameplay failure should remain a committed outcome when its rules specify that cost.

The transaction wrapper covers registered instant actions. Typed commands and event choices retain their existing execution paths. Their transaction contracts require a separate audit.
