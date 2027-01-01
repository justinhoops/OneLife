# Start Life — Phase 6: scenarios

Scenarios are curated **open-ended** age-14 lives alongside Random and Custom. The selected scenario owns only opening conditions. No new yearly domain, compulsory quest, achievement reward, locked career, or scripted outcome is introduced. Identity, family names/rosters and appearance use the existing seed; changing scenario retains the seed, and generating another life changes the seed while retaining the selected scenario. The appearance editor works in all three modes.

| Scenario | Context / household | Location / school | Actual opening effects |
|---|---|---|---|
| Against the Odds | Precarious / one parent | Ironwood / underfunded | $100 cash, financial stress from precarious context, survival instinct, teacher support −8, future readiness −5 |
| The Head Start | Supported / two parents | Harbor Point / competitive | $1,500 cash, supported context's financial buffer, teacher support +8, future readiness +8; high local costs |
| Scholarship Chase | Ordinary / two parents | Maple Junction / competitive | Academic origin, driven trait, grades 72, teacher support 60, belonging 38, future readiness +10 |
| Athletic Prospect | Ordinary / two parents | Cedar Flats / close-knit | Athletic talent, steadfast trait, grades 46, belonging +4; no team spot granted |
| Young Entrepreneur | Ordinary / one parent | Breakwater / close-knit | Entrepreneurial talent, adventurous trait, $500 cash, future readiness +8; no business granted |
| New Kid | Ordinary / two parents | Mesa Grove / chaotic | Belonging 25, teacher support 30, reputation 40, initial peer bond 8; no past move simulated |
| Family First | Precarious / relative guardian | Maple Junction / close-knit | Empathetic trait, caregiving load 42, grades 42, belonging 40, future readiness −5; no player dependents |

Cash is the existing starting-context cash, not a scenario bonus. The specific school is authored intentionally rather than sampled from the geographic weights. The school and family systems apply their existing domain mechanics. No extra cash, rewards, athlete selection, academic credential, or financial settlement is injected.

The chooser previews the actual state, provides another seeded identity if requested, and won't begin a scenario before selection. Scenario identity is historical (optional save v71 field); the opening chapter, profile and final review show where the life began even if circumstances later change. Older saves and new Random/Custom lives remain unlabeled.

## Start screen presentation refinement

- Shorter introductory heading layout and mode changes return to the top of the new mode.
- Random and selected-scenario previews place **Generate another life** immediately beneath the profile, followed by primary stats, opening context, and a compact birthplace/school summary.
- Household members and secondary life details remain independently expandable; the explicit custom review opens its life details by default. Natural talent is displayed immediately when present.
- Scenario cards use story-first introductions with distinct icon tiles and concrete opening effects after selection. No generation, persistence, portrait rendering, or appearance assets changed.

## Verification
Focused tests cover seven scenario configurations, determinism, seed variation, round-trip, age-up, appearance customization, prior-save migration and the simulator scenario-selection flow. The full regression suite and physical-device performance were not run.

Presentation refinement: the Random preview/reroll/identity journey and Scenario selection/save restoration UI tests passed on the iPhone 17 Pro simulator. Both assert that reroll is reachable without scrolling. The Random test now scrolls disclosure rows above the fixed dock before tapping and accounts for the identity list's preceding Origins/Appearance sections. Custom mode was not separately rerun for this presentation pass.
