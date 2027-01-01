# Phase 1 — Feature integration audit

## Scope and evidence

This audit inventories the current source tree and provides a production-code smoke runner. It does not change gameplay rules. The generated [source inventory](FeatureIntegrationInventory.json) lists registered actions, typed commands, and system declarations with file and line references.

A source reference is a lead for inspection. It does not prove that a player can reach a screen or that an action changes the intended state. A missing explicit UI reference can also mean a generic route supplies the action dynamically.

## Run

```sh
bash Scripts/run_feature_audit.sh --inventory-only
bash Scripts/run_feature_audit.sh
```

Regenerate the inventory after changing source references with `python3 Scripts/inventory_features.py`. The full command compiles against the same production Swift sources as the core probe, then runs deterministic fixture checks. The first compilation can take several minutes on macOS. The runner exits nonzero on any failed check. It currently exposes the known politics entry defect. It does not execute SwiftUI or prove navigation from a fresh life.

## Integration map

The state column names the canonical area of `LifeState`. Its Codable implementation and nested Codable states provide the save path. Each row still needs a player-route test and a feature-specific round trip before it can be marked fully verified. Source names refer to files under `OneLife/`.

| Feature | Player entry / presentation | Execution and yearly owner | State | Evidence |
|---|---|---|---|---|
| School / college | Career or School tab, school commitments and education actions | `EducationSystem`, `ProgressionSystem`, `LifeSimulator.ageUp` | `education`, `stats` | School fixture smoke check |
| Athletics | School sport actions, athlete profile | `AthleteSystem` | `athlete` | Sport selection fixture smoke check |
| Ordinary career | Career tab → My job / Find or change jobs | `CareerSystem`, `ProgressionSystem`, `YearlyTickCoordinator` | `career` | Four direction fixture checks |
| Special careers | Career tab → Special careers | `CareerOpportunitySystem`, `CareerSystem` | `career` | Route audit pending |
| Politics | Special careers → Run for city council; office actions | `PoliticsSystem` via career effects and yearly coordinator | `career.politics` | Confirmed entry ordering failure |
| Founder / venture | Career detail → entrepreneurship / founder sections | `VentureSystem`, `FounderSystem` | `career.venture`, `career.founder` | Venture offer fixture smoke check |
| Diamond institutions | Career tab → Diamond careers | `DiamondFounderSystem`, `CareerSystem` | `career` | Existing tests have failures; route audit pending |
| Electronics / creative projects | Career detail → product evaluator / creative projects | `ConsumerElectronicsSystem`, `CreativeProjectSystem` | `career` | Route audit pending |
| Police career | Career tab → Special careers → police section | Typed `lawEnforcement` command, `LawEnforcementSystem` in career yearly resolution | `career.lawEnforcement` | Typed entry fixture smoke check |
| Crime / organizations | Special careers → criminal career and organization controls | Typed commands, `CrimeSystem`, `CriminalLegalSystem` | `career.criminalPath`, `legal` | Route audit pending |
| Legal cases / defense | Career detail → legal cases and counsel | Typed legal commands, `CriminalLegalSystem`, `LegalSystem` | `legal` | Route audit pending |
| Prison | Prison glance / restricted contact card → prison detail | Typed prison commands, `PrisonSystem` | `prison` | Route audit pending |
| Finance / debt | Money tab → household / debt relief | `FinanceSystem`, `HouseholdFinanceSystem`, `EconomyCalculator` | `finance`, `cash` | Route audit pending |
| Assets / housing | Money tab → Assets → owned items / listings | Typed asset commands, `AssetSystem`, finance settlement | `assets`, `finance` | Home purchase fixture smoke check |
| Health / recovery | Vitality / Health overview → health actions | `ConditionHealthSystem`, `HealthSystem`, `MortalitySystem` | `health`, `recovery` | Route audit pending |
| Partner | People tab → partner detail and contextual actions | `SocialReactivitySystem`, `RelationshipSituationSystem` | `partner`, `formerRelationships` | Route audit pending |
| Family / children | People tab → family / child detail | `FamilySystem`, `FamilyAppraisalSystem`, `FamilySituationSystem` | `family` | Childfree intention fixture smoke check |
| Friends / teachers / coworkers | People tab → selected person / contextual actions | `DynamicCastSystem`, `NPCObservationSystem`, `CastSituationSystem` | `npcs` | Route audit pending |
| Personality / reactions | Actions, selected people and event outcomes | `PersonalitySystem`, `ReactionResolver`, `PlayerDecisionSignalSystem` | `personality`, `reactions`, `recentDecisionSignals` | Route audit pending |
| World / policy | Yearly summary and contextual effects | `WorldSystem`, `SimulationPolicySystem` | `world` | Route audit pending |
| Events / life threads | Yearly choices, instant outcomes, dashboard pressure cards | `NarrativeEventSystem`, `EventChoiceCoordinator`, `LifeThreadSystem` | `pendingEvent`, `lifeThreads`, event history | Route audit pending |
| Life creation / review | Creation flow, Age Up, Life Review, New Life | `LifeGenerationSystem`, `LifeSimulator`, `YearSummarySystem` | `character`, `isGameOver`, `endReason` | Annual tick and disk round-trip fixture |

## Confirmed finding

Politics entry checks for $25,000 before execution. The instant coordinator charges $15,000 before the career effect calls `PoliticsSystem.entryIssue` again. At $25,000–$39,999, the action can return an outcome and deduct money while leaving the office unset. At $40,000 the same fixture enters successfully. The smoke runner tests the boundary values and the actual office transition.

## Remaining verification

- Run navigation tests from a fresh life for each feature, including prerequisite discovery.
- Exercise success, intentional failure, recovery, and unavailable states through the same requests the UI sends.
- Assert the intended state transition and cost, then advance a year and save/reload the feature state.
- Check contextual actions with the correct person or entity target. The generic performance probe excludes 67 contextual actions.
- Triage the current eight unit-test issues separately. A successful build and a non-nil action outcome do not establish feature integration.

The smoke checks use constructed prerequisite states. They cover selected paths only and do not certify the full map. Feature repairs and transactional changes belong to Phase 2.

## Initial run

The source inventory found 182 registered actions, 69 typed commands, and 68 system, coordinator, or resolver declarations. The executable smoke runner passed 15 checks and failed 3 politics boundary checks. Its successful checks cover career directions, school, athletics, police entry, paid leave, home purchase, family intention, venture income, and a generic annual tick with disk save/load.

The iOS simulator build succeeded. The full unit suite ran 431 tests and reported 8 issues. Those issues include decision signals, annual state validity, vehicle maintenance and migrations, property amenities, and Diamond career selection.

Two existing UI journeys were run. The new-life → school action → Age Up journey passed. The career navigation journey failed on an Age Up visibility assertion and an ambiguous `Domain Love` button query. This establishes a test failure and an accessibility-query ambiguity. It does not establish that the underlying career action is broken.

The inventory includes textual handler and test references for registered actions. These references can be indirect or coincidental. UI test queries expressed as strings are not included in the action ID reference lists.
