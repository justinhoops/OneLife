# Claude independent audit report (A1–A6)

## Baseline and method

- **Commit:** `341599478e398c4713b034d2f336e72e53943747`, branch `codex/phase0-core-simulator`, plus the uncommitted working tree (72 status entries before this report was added).
- **A1–A6 method:** static review using targeted reads (`cat`, `sed`, `grep`, `awk`, `wc`, read-only `git`). No finding below has been reproduced by a purpose-built test.
- **Baseline run:** made after the review. Results are in the last section.
- **Line numbers** are approximate to within a few lines.

## Suggested order

1. Investigate the failing core probe and UI tests.
2. A4-001 save preservation.
3. A2-001 wrong pressure penalties.
4. A3-001 unlimited organization actions (needs a product decision).
5. A1-001 yearly totals.

## Findings

### A1-001 — Yearly totals leave out applied changes
- **Severity:** Medium. The year result can disagree with actual stats.
- **Confidence:** High on the omission; not reproduced.
- **Source evidence:** `PersistentSituations.swift` `YearlyTickCoordinator.resolveCore`. `baseDeltas` (~2076) omits founder health/relationship/cash (~1964–1969), prison cash/health (~2042–2046) and venture health/relationship/owner pay (~1940–1956).
- **Affected systems:** career, enterprise, prison, finance, health, year summary.
- **Player-facing consequences:** stats or money change without appearing in the year's totals.
- **Recommended remediation:** add the amounts actually applied into `baseDeltas`.
- **Implementation acceptance criteria:** reported deltas equal before/after differences for founder, venture and prison lives.
- **Required regression tests:** extend `yearlyOutcomeDeltasMatchTheStateThatActuallyLanded` with those three setups.

### A1-002 — Law enforcement draws randomness before success
- **Severity:** Low.
- **Confidence:** Low that it is reachable.
- **Source evidence:** `LifeSimulator.executeLawEnforcement` (~1544) advances `randomStreams.career` on live state; `LawEnforcementSystem.perform` helpers can return `nil`.
- **Affected systems:** career random stream, replay.
- **Player-facing consequences (potential):** a failed action changes later career outcomes.
- **Recommended remediation:** run on a candidate copy and commit only on success.
- **Implementation acceptance criteria:** a refused or failed command leaves state identical.
- **Required regression tests:** each command with missing targets or case data; compare state.

### A1-003 — Plugin ownership is convention only
- **Severity:** Low (two plugins registered).
- **Confidence:** High.
- **Source evidence:** `LifeSystems.swift` `YearlyDomainRegistry` (~1417–1529) passes the whole `LifeState`; no read of `.owner` found.
- **Affected systems:** yearly extensions.
- **Player-facing consequences (potential):** a future plugin alters another domain or double-applies.
- **Recommended remediation:** document `owner` as descriptive and test each plugin's writes.
- **Implementation acceptance criteria:** every registered plugin has a test bounding its changes.
- **Required regression tests:** before/after state comparison per plugin.

### A2-001 — Family and relationship pressure ignores source
- **Severity:** High. Positive events can penalize the player.
- **Confidence:** High from code; not reproduced.
- **Source evidence:** `FamilySystem.resolveYear` (`EssentialLifeDomains.swift` ~3266) sums by target. Relationship-targeted pressure is treated as money pressure; family-targeted as illness. Path: `PrisonState.swift:419` ("Contact softened the sentence") and `:413` ("A prison call reached home"), if still held at family resolution.
- **Affected systems:** family, relationships, prison, career, education.
- **Player-facing consequences:** love drops, resentment or caregiving load rises, with the wrong explanation.
- **Recommended remediation:** branch by source and kind; do not open penalty threads for positive events.
- **Implementation acceptance criteria:** positive contact causes no penalty; messages name the real cause.
- **Required regression tests:** one year per source alone, checking love, resentment, caregiving load and notes.

### A2-002 — Legal and identity threads have no targeted receiver
- **Severity:** Medium.
- **Confidence:** Medium-high.
- **Source evidence:** no targeted pressure read found. Senders include `CriminalPathState.swift:1085` and `PrisonState.swift:334`. A generic sum at `PersistentSituations.swift:537` still counts open threads.
- **Affected systems:** legal, identity, life threads.
- **Player-facing consequences:** text promises an effect not found, while using one of three slots.
- **Recommended remediation:** product decision: connect a receiver, or make them narrative-only outside the slots.
- **Implementation acceptance criteria:** each stated effect is measurable, or the promise is removed.
- **Required regression tests:** same seed with and without the thread.

### A2-003 — Three-thread cap can drop new pressure
- **Severity:** Medium.
- **Confidence:** High that threads are discarded; frequency unmeasured.
- **Source evidence:** `LifeThreadSystem.open` sorts and keeps three (~3595). Caregiving alone sends three.
- **Affected systems:** all consequence senders and receivers.
- **Player-facing consequences:** a pressure may never apply.
- **Recommended remediation:** decide whether the cap is for display or simulation. The cap itself is intentional.
- **Implementation acceptance criteria:** the rule is documented and followed.
- **Required regression tests:** burnout plus caregiving; assert which effects remain.

### A3-001 — Organization actions have no yearly limit
- **Severity:** High.
- **Confidence:** High that no limit exists; balance impact unmeasured.
- **Source evidence:** `CriminalPathState.swift:1272–1327`, called from `ContentView.swift:4356–4394`. Negotiate and build-relationship are free; attack has no upfront cost and does not register a crime; reward costs $500.
- **Affected systems:** crime organization, legal exposure.
- **Player-facing consequences:** repeated taps can replace years of progression.
- **Recommended remediation:** product decision: yearly limit per rival/specialist; register attacks as crimes.
- **Implementation acceptance criteria:** a second same-year attempt is refused with state unchanged.
- **Required regression tests:** each action twice at one age through `execute`. `OneLifeTests.swift:2545` repeats relationship building eight times; confirm intent.

### A3-002 — Drug formula improvement has no yearly limit
- **Severity:** Medium.
- **Confidence:** High on repetition; unmeasured for balance.
- **Source evidence:** `CrimeSystem.improveDrugFormula` (`CriminalPathState.swift:1036`), $500 each, until quality 100.
- **Affected systems:** drug enterprise, cash, heat.
- **Player-facing consequences:** quality maxed in one year, raising later payouts.
- **Recommended remediation:** one improvement per year.
- **Implementation acceptance criteria:** second same-year attempt refused, state unchanged.
- **Required regression tests:** repeat at one age; compare multi-year payouts.

### A3-003 — Routine repeats only partly diminish
- **Severity:** Medium.
- **Confidence:** High on code path; low on impact.
- **Source evidence:** `InstantActionCoordinator.resolveCandidate`: `firstMeaningfulUse` is true on every use of a non-adaptive, non-income action. Scaling covers effect ranges, not domain effects.
- **Affected systems:** influence, personality, decision signals, career, family.
- **Player-facing consequences:** repeats may give full domain progress.
- **Recommended remediation:** derive first use from the year's use count; decide whether domain effects diminish.
- **Implementation acceptance criteria:** signals record once per year per action.
- **Required regression tests:** one action three times, recording each change.

### A4-001 — A rejected save can be lost despite being reported safe
- **Severity:** High (permanent loss).
- **Confidence:** High from code; not reproduced.
- **Source evidence:** `LifePersistence.preserveRejectedSave` copies only when no `.preserved` file exists and skips legacy paths; `clear()` deletes legacy files.
- **Affected systems:** persistence, New Life.
- **Player-facing consequences:** a second bad save, or a rejected older save, can be destroyed.
- **Recommended remediation:** unique preserved filenames; retain rejected legacy files.
- **Implementation acceptance criteria:** every rejected save exists after New Life and another commit.
- **Required regression tests:** two successive bad saves; rejected `v2` file then New Life.

### A4-002 — Migration steps do not accumulate from version 31
- **Severity:** Low now; hazard for future changes.
- **Confidence:** High on control flow.
- **Source evidence:** `LifePersistence.migrate`: versions up to 31 fall through to `case 31`; later versions run one branch. The peak-cash seeding in `case 49` applies only to version 49.
- **Affected systems:** migrations, Life Review.
- **Player-facing consequences:** older lives may show a lower peak cash.
- **Recommended remediation:** run each step when the saved version is below its target.
- **Implementation acceptance criteria:** version 48 gets the same seeding as 49.
- **Required regression tests:** version 48 and 49 fixtures with cash above stored peak.

## A5 — Scalability (design review, not defects)

- Yearly plugins exist; persistence, actions and UI are separate integration work.
- `WorldState.setResidence` has no player-facing caller (only tests found). Moving still needs a command, costs, consequences and UI.
- Career state is spread over several optional sub-states and special cases, referenced in 14 files. Define and test which careers may coexist before adding one.
- `resolveCore` and `LifeSimulator` strain the Rule of Two. A new framework is not recommended.

Extension checklist: owner; save default, version and migration test; yearly timing; activation; matched availability with a yearly limit; totals; pressure receiver that checks source; UI and Life Review; replay, reload and rejection tests.

## A6 — Coverage gaps

- The save replay gate drives lives with `simulate`, not player taps.
- The integration audit notes the core probe excludes contextual actions.
- Crime organization tests call `CrimeSystem` directly, bypassing availability.
- Device responsiveness, accessibility and human playtests remain unverified.

## Baseline run (iPhone 17 Pro Max simulator, iOS 26.4)

| Check | Result |
|---|---|
| Unit tests | 530 of 530 passed |
| UI tests | 72 passed, 8 failed on first run |
| Save replay gate | Passed: 45 lives, 45 saves, 45 replays |
| Core probe | Failed: personality cadence 0.598, requires 0.80 |
| Feature audit | Stopped: stale inventory |
| Performance gate | Not rerun |

Failing again on a serial rerun (undiagnosed):

- `testAssetShopSupportsDuplicatesHousesSalesAndGunLock` — no "Confirm purchase" button.
- `testVehicleStoreBrowsesAircraftAndBoatsWithOwnershipAndSale` — no "Confirm purchase" button.
- `testPlaytestModeRecordsAnnotationAndOffersExport` — no "Menu" button.
- `testCustomLifeSectionEditsPreviewApplyCancelAndRetainDraft` — expected $500, got $100.
- `testAssetShopRemainsUsableAtAccessibilitySize` — assertion false.
- `testCollegeFoundationAndTransferJourney` — assertion false.
- `testSelectedPartnerSuggestionUsesCenteredOutcomeAndAccessibleControls` — assertion false.

`testPublicHealthHeadlineAndAdjustedCarePreview` passed on rerun (possibly flaky).

The replay gate's 45 lives never opened the `promotionCare` or `debtTrust` arcs. An earlier note reports all three arcs reached, from a different cohort.

Logs and result bundles: `/tmp/onelife-baseline` (temporary).

## Not covered

`ReactionResolver` and partner-system response; duplicated logic beyond debt actions; law enforcement, creative and founder command limits; measured balance comparisons.
