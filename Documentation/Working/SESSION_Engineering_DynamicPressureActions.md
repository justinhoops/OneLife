# Session — Dynamic Pressure and NPC Actions

**Status:** Complete — implementation and focused verification recorded in `Documentation/ROADMAP.md`.
**Batch:** Slice 1

## Action IDs and rules

- `protectSleepTonight`: Health/body pressure Medium+.
- `delegateOneThing`: employed and Cash/workload High; workload −14, burnout −5, performance −2.
- `takeSickDay`: employed, at least one paid-leave day, Cash/workload Medium+; consume one day and lower workload/burnout/performance.
- `negotiateOnePayment`: unsecured debt and Cash/burn High; reuse the hardship-extension finance path.
- `manageTheFlare`: active condition and Health/body Medium+; reuse condition management.
- `fightBackWithCare`, `pushThroughFaster`: Health/body High or Cash/workload High; opposing recovery/momentum trade-offs.
- `planLowPressureNight`: focused partner with resentment ≥35 and reserved personality.
- `askPartnerForHelp`: focused supportive partner and workload or caregiving load ≥45.
- `addressJealousy`: focused cast member has an active jealous circumstance.
- `askFamilyQuietly`: focused family contact bond ≥40 and caregiving load ≥8.
- `callChildWithoutAdvice`: focused non-dependent adult child outcome is finding footing or needs support.
- `sendMoneyQuietly`: focused non-dependent adult child needs support and player has $500.

## Boundaries

- Pressure checks belong to `RequirementEvaluator` and `PressureResolver`.
- Career mutations remain in `CareerSystem`; payment relief remains in `HouseholdFinanceSystem`; family/child mutations remain in `FamilySystem`; jealousy removal and NPC rapport remain in `SocialReactivitySystem`.
- Focused actions are excluded from domain grids and offered through the existing Suggested row.
- `PersonReference.child(String)` identifies an existing `ChildState.id`; no new persistence model is introduced.
- All actions use `InstantActionCoordinator` and simulator `record`/`commit` flow.
