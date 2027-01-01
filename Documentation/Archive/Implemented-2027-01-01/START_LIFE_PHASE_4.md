# Start Life — Phase 4: geographic origins

New random and custom lives receive a deterministic hometown. Custom creation offers automatic generation or a staged selection grouped by region; Apply commits the choice, Cancel discards it. Random and full review cards disclose the local tradeoffs. The opening chapter, identity sheet and end-of-life review retain the birthplace.

## Catalog
All locations are fictional and use the game's existing currency, macroeconomy and policy abstractions. They are designed for gameplay balance, not demographic accuracy.

| Region | City | Settlement | Cost | Labor | Safety net | Random weight |
|---|---|---|---|---|---|---:|
| Coastal | Harbor Point | Metro | Expensive | Resilient | Strong | 22% |
| Coastal | Breakwater | Regional city | Standard | Volatile | Strong | 14% |
| Interior | Maple Junction | Regional city | Standard | Balanced | Standard | 17% |
| Interior | Ironwood | Small town | Affordable | Volatile | Standard | 12% |
| Southern belt | Mesa Grove | Metro | Standard | Resilient | Thin | 22% |
| Southern belt | Cedar Flats | Small town | Affordable | Balanced | Thin | 13% |

School generation uses a separate seed lane, with all five environments possible everywhere. In competitive/affluent/underfunded/close-knit/chaotic order, metro weights are 40/20/20/5/15, regional city 20/15/20/30/15, small town 10/10/30/40/10. These are authored design weights, not empirical claims.

## Integration
World owns the persisted origin and local profile. Existing policy modifiers provide cost, layoff and unemployment support differences; geographically located lives additionally receive +6/0/-6 hiring chance points according to local labor resilience. Macro shocks are unchanged. Education owns school distribution. No additional settlement path or year tick is introduced. Existing random stream positions, public health, starting identity, household, cash and stats are preserved when selecting a hometown.

Save v68 adds optional birthplace. Older saves remain unlocated with their existing profiles and school environments. Relocation, international countries, geographic event packs and local industry catalogs are deliberately outside this phase.

## Verification
Tests cover generation coverage and seed stability, independent school patterns, custom selection, economic and hiring effects, save round trip, legacy migration, and cancellation/commit/relaunch in the start screen.

- Host probe: passed 200 seeded lives and all policy, seed and persistence checks.
- Release host performance gate: passed three runs; median yearly p95 0.199 ms.
- iOS simulator: three targeted model tests passed. Initial UI automation selected the fixed start dock rather than the partially obscured birthplace row; follow-up test scrolls the row clear of the dock.
- Final iOS simulator UI test: passed cancellation, apply, life commit, relaunch, and the saved hometown in the identity sheet. The hometown row has an explicit VoiceOver label and value.
- Full regression suite and physical-device performance were not run.
