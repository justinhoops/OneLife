# Law Enforcement Career Track — Locked Planning Document

**Status:** Locked planning (spitball complete). Slices 1–4 are COMPLETE and console-tested.  
**Date:** 2026-10-18  
**Owner:** COO  
**Type:** Permanent  

## Vision

Law Enforcement is the opposing force to the existing Crime/Enterprise track. It reuses notoriety, trust, hierarchy, and heat data rather than inventing a parallel system. The career feels like an investigation and operations loop: player choices (instant actions) build case knowledge and pressure; yearly resolution aggregates outcomes, promotions, trauma, and consequences. Success is never guaranteed and scales with skill, experience, case knowledge, and target notoriety.

## Core Rules (Locked)

- Start as Police Officer. Specialized tracks (DEA-style, FBI-style, SWAT) unlock via rank or college/prior path.
- Dirty/corrupt path is a slide from the police base, not a separate starting career. Turning a blind eye or participating unlocks more dynamic actions while raising internal heat and exposure risk.
- Once you study a gang/enterprise enough, you learn their traits: member loyalty, who is easy to flip, and visible hierarchy pieces. This information is inspectable and directly affects flip/arrest/raid odds.
- Operations are chosen by notoriety band. Low notoriety + low trust = easier early wins that build skill and personal notoriety for harder targets. High notoriety (especially cartels) is dangerous.
- Coworkers exist as lightweight specialists (raid, interrogation, political cover). Leaning on them improves high-risk actions but can create political or loyalty complications.
- Instant actions drive case progress. Yearly resolve handles promotions, major outcomes, trauma, heat, and family/public consequences.
- Diamond path is deferred until Normal + one Special path feels good. It will be rare high-weight outcomes (clean legendary bust or deep corrupt power) with strong legacy and next-life echoes.

## Entry & Progression

- **Default entry:** Police Officer (patrol / basic investigations).
- **College / prior path:** Faster unlock of specialized tracks at lower rank.
- **Rank ladder:** Officer → Detective → Sergeant → higher. Specialized careers open as choices on promotion.
- Player picks a primary specialization. Shifting later costs time, trauma, or internal heat.
- Dirty path becomes available from police base once certain actions or thresholds are crossed.

## Investigation Loop

1. Select or continue an active operation (mostly gangs and drug enterprises; cartels later and higher risk).
2. Instant actions (skill + experience + case knowledge + RNG) build progress:
   - Gather evidence / piece hierarchy
   - Set stings
   - Make arrests
   - Attempt flips
   - Raid (with optional coworker support)
3. Studying a target long enough unlocks trait visibility: loyalty levels, easy-flip targets, and hierarchy holes. These appear in the inspect layer and improve relevant action odds.
4. Yearly resolution aggregates the year's actions into case progress, promotions, trauma load, internal heat, public trust, and outcomes.
5. Failed flips or noisy actions can make the target smarter (higher loyalty, better counter-moves).
6. Hidden top members stay hidden until enough pieces are gathered. Arresting lower members can open or close flip windows depending on loyalty.

## Specializations (Implement One at a Time)

1. **Police Officer base** (first slice) — Rank ladder, basic investigation loop against low-notoriety targets, coworker stubs, dirty-path on-ramp.
2. **DEA-style (drug operations)** — Hierarchy piecing, flips, stings, raids, direct Crime-track interaction. Cartels are late high-risk targets.
3. **FBI-style (intelligence)** — Longer clandestine cases. Emphasis on surveillance and multi-year intelligence builds over immediate street busts.
4. **SWAT / tactical** — Higher violence and injury/trauma risk. Faster resolution on raids. Strong coworker specialization payoff.
5. **Dirty cop slide** — Unlocks dynamically. Expanded dynamic actions and higher-risk options.

## Dirty Cop Path & Dynamic Actions

Categories locked now (exact action list and flavor revisited when the slice is active):

- Look the other way / protect a target
- Take a cut or payment
- Tip off a target
- Run protection or low-level enterprise support
- Deeper participation that can eventually bridge into Crime/Enterprise mechanics

Unlock rules: progressive thresholds from police base actions. Each step raises internal heat and exposure risk while unlocking the next tier of dynamic actions. Full list and DomainNote flavor defined in the dirty-path implementation slice.

## Integration Points

- Crime/Enterprise: reads and writes notoriety, trust, hierarchy, heat. Successful LE actions can reduce opposing notoriety or create lasting narrative memory.
- Fame Web: clean high-profile busts → culturalFame + knownFor; scandals or dirty path → notoriety.
- Health: physical injury + chronic trauma/stress (management streaks, grounded vs resilient recovery).
- Family: absences, public image pressure, adult-child stories shaped by parent risk and reputation.
- Instant vs Yearly boundary respected. All case-building actions are instant tier.
- Glanceable metrics card (rank, case knowledge, trauma, heat, public trust) similar to Athlete metrics.

## Implementation Order

1. Police Officer foundation (state model, rank ladder, basic instant actions, low-notoriety case loop, coworker stubs, dirty-path on-ramp). **COMPLETE.**
2. DEA-style specialization (drug crew, buy-bust, shared `drugPressure`). **COMPLETE.**
3. Dirty cop depth (cut, tip, protection). **COMPLETE.**
4. FBI-style and SWAT as parallel specializations reusing the same case/instant framework. **COMPLETE.**

Each slice must be console-testable and playable before the next begins.

## Deferred

- Diamond path (legendary clean or corrupt outcomes).
- Deeper dirty participation that bridges into a Crime career, and losing the job to internal affairs.
- Full coworker personality and long-term relationship simulation (lightweight specialists only for first slices).
- Cartel-scale operations (after DEA-style is solid).

## Next Step

Slices 1–4 are COMPLETE. `LawEnforcementFoundationTests`, `LawEnforcementDEATests`, `LawEnforcementDirtyPathTests`, and `LawEnforcementBranchTests` passed on the iPhone 17 simulator. The locked implementation steps are done. Deferred items stay deferred.

---

# Slice 1 — Police Officer Foundation (COMPLETE)

**Status:** Complete 2026-10-18. Console-tested by `LawEnforcementFoundationTests`.  
**Playable bar:** Join the force, work one low-notoriety street case through study → arrest/flip/raid, see traits change the odds, age up into a promotion check, and round-trip the save. No DEA, FBI, SWAT, cartel, or dirty action beyond the on-ramp.

## Seam with the current game

Crime data lives on the player's own `CareerState.criminalPath` (`CriminalPathState`: `notoriety`, `heat`, `gangTrust`, specialists with `loyalty` and `knownFacts`). `WorldState` has no opposing gangs. `LegalState` is the player's exposure as a suspect, not an investigator file.

This slice does not invent a second notoriety system and does not pretend a world gang catalog already exists. It stores LE case files that use the same scales and the same inspect rule as `SpecialistState.knownValue`: the number exists in state, and the inspect layer prints it only after `knownFacts` contains the fact.

A later DEA slice can bind a case file to a live `CriminalPathState` when one exists. This slice has no such binding. Joining the force requires `criminalPath == nil` and `prison.isIncarcerated == false`.

Pay stays on the existing career ladder. Joining sets `careerClass = .special`, `specialCareerID = .lawEnforcement` (new case), `track = .careService`, `level = .entry`, and `workplace.employer = .government`. Officer stays entry, Detective maps to established, Sergeant maps to senior, so `EconomyPolicy.salary` pays them. No new ordinary `CareerOccupation`.

Rolls use the career random stream only. Chance values are clamped to 8...88. A roll of 1...100 succeeds when `roll <= chance`.

There is no Grounded/Resilient mode in the current model. Yearly trauma recovery is one function, `yearlyTraumaRecovery`, so a later mode can change that number without retuning actions.

Persistence is save version 53. `lawEnforcement` decodes with `decodeIfPresent`. Old saves stay nil. Migration does not roll RNG.

## State

`CareerState.lawEnforcement: LawEnforcementState?`

`LawEnforcementState`

- `rank`: `officer`, `detective`, `sergeant`. Start `officer`.
- `yearsInRank`: start 0.
- `skill`: 0...100. Start 22, or 30 when `academyBoost` is true.
- `experience`: start 0. +1 when an instant succeeds, except Look the Other Way.
- `trauma`: 0...100. Start 4.
- `internalHeat`: 0...100. Start 0. This is the glance "heat" for a cop. Target heat is separate and lives on the case.
- `publicTrust`: 0...100. Start 58.
- `dirtyTier`: start 0. This slice can raise it to 1 and no higher.
- `academyBoost`: true when `credentialProgress >= 40` at join.
- `specializationUnlockRank`: `detective` if `academyBoost`, otherwise `sergeant`. Stored so later slices can open DEA/FBI/SWAT. This slice never offers that choice.
- `closures`: start 0.
- `activeCaseID`: optional.
- `cases`: `[LECaseFile]`, cap 4.
- `coworkers`: the three stubs below.
- Year flags, cleared at the end of yearly resolve: `actedThisYear`, `pressureThisYear`, `failedFlipThisYear`, `failedRaidThisYear`, `dirtyThisYear`, `raidCoworkerSpecialty`.

`LECaseFile`

- `id`, `name`
- `notoriety`, `heat`, `organizationTrust` (same 0...100 meaning as crime notoriety, heat, and gang trust)
- `studyCount`, `caseKnowledge` 0...100, `peakKnowledge`, `yearsOpen`
- `status`: `active`, `frozen`, `closed`, `cold`
- `members`: `[LECaseMember]`

`LECaseMember`

- `id`, `name`, `role`: `street`, `lieutenant`, `hiddenBoss`
- `visibility`: `hidden`, `suspected`, `identified`
- `loyalty`, `flipDifficulty` (stored from the start, hidden until learned)
- `knownFacts`: `"loyalty"`, `"flip"`
- `arrested`, `flipped`

Inspect prints a fact only when `knownFacts` contains it. Otherwise it prints `Unknown`. A suspected hidden boss prints `Unidentified senior` and never prints loyalty or flip difficulty in this slice.

`LECoworker`: `id`, `name`, `specialty` (`raid`, `interrogation`, `politicalCover`), `favorOwed` 0...100.

Seeded coworkers: Reyes (raid), Okonkwo (interrogation), Pell (political cover). `favorOwed` starts at 0.

## Seeded cases

Two fixed low-notoriety crews. No random names. East Yard is active. Lowline is frozen until the player switches or East Yard closes.

East Yard crew — notoriety 14, heat 8, organization trust 46.

| Member | Role | Loyalty | Flip difficulty | Starts as |
| --- | --- | --- | --- | --- |
| Luis Ortega | street | 38 | 27 | suspected |
| Amy Cho | street | 55 | 35 | hidden |
| Ben Ruiz | street | 71 | 43 | hidden |
| Inez Calder | lieutenant | 64 | 50 | hidden |
| Unidentified senior | hidden boss | 82 | 81 | hidden |

Lowline runners — notoriety 20, heat 10, organization trust 52. Same shape, shifted loyalty: street 44 / 58 / 74, lieutenant 68, boss 84. Flip difficulty stays `loyalty / 2 + role bonus` (street +8, lieutenant +18, boss +40), clamped 5...95. Only the first street member starts suspected.

A replacement crew after a close uses notoriety `min(28, closed notoriety + 4)`, trust 50, heat 12, and the Lowline loyalty row. Still a street crew. Nothing above 28 exists in this slice.

## Trait unlock

Gather Evidence and Set a Sting are the only study actions. Success or failure increments `studyCount`, then:

- At 3: every suspected or identified street member learns `loyalty`.
- At 5: those same members learn `flip`.
- At 7: the lieutenant becomes suspected. If any street member is already arrested or flipped, the lieutenant becomes identified and learns both facts.
- At 7, and at least one street arrest or flip: the hidden boss becomes suspected, labeled Unidentified senior, with no facts.

A sting success also reveals the hidden street member with the lowest loyalty (Amy Cho on East Yard). Ties break by id.

Hidden bosses cannot be arrested or flipped in this slice.

## Instant actions

All of these are instant-tier. Annual windows use the existing action-use record.

**Join the force** (`joinPoliceForce`), once.

Requires an adult who is not incarcerated and has no `criminalPath`. Creates the state, both cases, and the three coworkers. Sets the career fields above. Counts as `actedThisYear` on the join year.

**Open or switch case** (`switchStreetCase`), 1/year.

Activates a frozen street case and freezes the current one. `publicTrust - 2`. Case knowledge is kept on both files. The first case opened by joining does not spend this action.

**Gather evidence** (`gatherStreetEvidence`), 3/year. Study.

`chance = 58 + skill/5 - notoriety/4`.

- Success: case knowledge +8, skill +1, experience +1.
- Failure: case knowledge +2, target heat +4, trauma +2.

**Set a sting** (`setStreetSting`), 1/year. Study. Requires case knowledge ≥ 25.

`chance = 42 + skill/4 + caseKnowledge/5 + (studyCount >= 5 ? 8 : 0) - notoriety/3 - heat/10`.

- Success: case knowledge +12, reveal the lowest-loyalty hidden street member, experience +1.
- Failure: heat +10, organization trust +6, public trust −4, trauma +4.

**Make an arrest** (`makeStreetArrest`), 2/year. Requires a suspected or identified member who is not the hidden boss.

`loyaltyTerm = known loyalty ? loyalty/5 : 12`.  
`rankBonus` is 0 / 6 / 10 for officer / detective / sergeant.  
`chance = 36 + skill/3 + caseKnowledge/4 + experience/8 + rankBonus - loyaltyTerm - notoriety/4`.

Knowing a reluctant member helps (Luis at 38 contributes 7, which is better than the fog penalty of 12). Knowing a loyal member hurts (Ben at 71 contributes 14). That is the trait payoff.

- Success: `arrested`, case knowledge +10, public trust +6, trauma +3, experience +1. Arresting the lieutenant also reveals the lowest-loyalty hidden street member.
- Failure: trauma +6, public trust −3, organization trust +8, that member's loyalty +6, heat +6, health −4 on the outcome.

**Attempt a flip** (`attemptStreetFlip`), 1/year. Requires an identified member who is not the hidden boss and not already flipped. An arrested member can be flipped only when an interrogation raid this same age put `flip` in their known facts.

`flipTerm = known flip difficulty ? flipDifficulty/4 : 14`.  
`interrogationBonus` is +12 when this age's raid used Okonkwo, otherwise 0.  
`chance = 30 + skill/4 + caseKnowledge/5 + interrogationBonus - flipTerm - organizationTrust/8`.

- Success: `flipped`, case knowledge +16, public trust +3, experience +1. If the lieutenant is still hidden, they become suspected.
- Failure: loyalty +10, organization trust +8, trauma +4, `failedFlipThisYear`. If loyalty is now ≥ 80 and the member was identified, visibility drops to suspected. Known facts stay. A suspected member cannot be flipped, so the window closes.

**Request raid support** (`requestRaidSupport`), 1/year. Requires case knowledge ≥ 40 and at least one identified member. The player picks one coworker.

`chance = 32 + skill/4 + caseKnowledge/4 + (raid coworker ? 18 : 4) + (sergeant ? 8 : 0) - notoriety/3 - organizationTrust/10`.

- Success: arrest every suspected or identified street member. Lieutenants are arrested only if already identified. The boss is never arrested. Case knowledge +18, public trust +8, trauma +8, health −6, that coworker's `favorOwed + 15`.
  - Okonkwo: the arrested street member with the lowest flip difficulty learns `loyalty` and `flip`, and their flip difficulty drops by 10 (floor 5). That opens the arrested-member flip rule above.
  - Pell: internal heat −4 (floor 0), public trust +4 more.
- Failure: trauma +12, health −10, public trust −8, heat +12, organization trust +10, `favorOwed + 8`, `failedRaidThisYear`.

**Look the other way** (`lookTheOtherWay`), 1/year. Requires `studyCount >= 3` on the active case.

No roll. This is the dirty on-ramp, not a study action, and it grants no experience.

Case knowledge −10 (floor 0), public trust −2, internal heat +8, `dirtyTier = max(dirtyTier, 1)`, target heat −6 (floor 0), organization trust +4, `dirtyThisYear`.

No other dirty action id exists. `dirtyTier` cannot pass 1.

## Yearly resolve

`LawEnforcementSystem.resolveYear` runs on age-up. It does not re-roll instant actions.

1. Recovery. If this year had no arrest, flip, or raid: trauma −4. If it did: trauma −1. Floor 0. This is `yearlyTraumaRecovery`.
2. Idle drift, only when `actedThisYear` is false: active case knowledge −5 (floor 0); public trust moves 1 toward 55.
3. Counter-move when target heat ≥ 50, or a flip failed, or a raid failed: organization trust +6. The suspected street member with the highest loyalty, if that loyalty is ≥ 70, returns to hidden. Year note: the crew got careful.
4. Close the active case when at least two street members are arrested or flipped and the lieutenant is no longer hidden. `closures + 1`, public trust +10, `careerReputation + 6`, `specialMomentum + 4`, trauma +2. Status `closed`. Seed and activate a replacement if fewer than two non-closed cases remain.
5. Otherwise, if `yearsOpen` reaches 3 after this tick and `studyCount < 3`, status `cold`, public trust −6, and a frozen case becomes active if one exists.
6. Then `yearsOpen += 1` on the case that was active at the start of the tick. A case opened by a close in this same tick starts at 0 and is not incremented.
7. Promotion, one roll, only if eligible.
   - Officer → Detective: `yearsInRank` at least 2 (1 with `academyBoost`), and either `closures >= 1` or (`skill >= 35` and some case `peakKnowledge >= 50`).
   - Detective → Sergeant: `yearsInRank >= 2`, and `closures` at least 2 (1 with `academyBoost`).
   - `chance = 50 + publicTrust/5 + skill/4 - trauma/5 - internalHeat/4`, plus 8 on the sergeant gate.
   - Success: rank up, `yearsInRank = 0`, `careerReputation + 4`, and `CareerLevel` maps as above.
   - Failure, or not yet eligible: `yearsInRank + 1`. A failed eligible roll adds the bullet "The promotion board passed you over."
8. If this year was not dirty, internal heat −3 (floor 0). If internal heat is still ≥ 40: bullet "Internal affairs has a file", public trust −2. The job is not lost in this slice.
9. One cross-domain consequence at most:
   - trauma ≥ 70: health burnout, major, 2 years, plus relationships, minor, 1 year.
   - else trauma ≥ 40: health burnout, minor, 1 year. If trauma is also ≥ 50, add the relationships consequence below instead of a second health hit.
   - else if trauma ≥ 50 or internal heat ≥ 25: relationships, minor, 1 year, headline "The job came home."
10. If any coworker `favorOwed >= 40`, one year note names them and the favor. No relationship simulation. Clear the year flags.

`peakKnowledge` updates whenever case knowledge changes.

## Glance and inspect

When `lawEnforcement` is present, the career glance shows rank, active case knowledge, trauma, internal heat, and public trust.

Inspect shows the active crew name, notoriety, target heat, and cohesion (`organizationTrust`) only after `studyCount >= 3`. Members show visibility. Loyalty and flip difficulty follow `knownFacts`. A coworker appears in the inspect list only when `favorOwed > 0`. Locked line, not a button: "DEA, FBI, and SWAT open at {specializationUnlockRank}."

Outcome text for arrest, flip, and raid includes the chance and the trait term that was used (`loyalty 38 → −7`, or `loyalty unknown → −12`).

## Console tests

`LawEnforcementFoundationTests`, constructed state, no UI required.

- Join seeds East Yard active, Lowline frozen, three coworkers, `dirtyTier` 0, and blocks when `criminalPath` exists or the player is incarcerated.
- Three gathers on a suspected member reveal Luis Ortega's loyalty. Two more reveal flip difficulty. Two more, after one street arrest or flip, show Inez Calder identified and the boss as Unidentified senior.
- Arrest chance against Luis is higher once loyalty is known than under the fog penalty. Arrest chance against Ben is lower once his loyalty is known.
- A failed flip that pushes loyalty to 80 or more drops an identified member to suspected, and the flip action is then unavailable.
- A raid that picks Reyes has a chance 14 higher than a raid that picks Pell or Okonkwo, before the sergeant bonus.
- Look the Other Way sets `dirtyTier` to 1, raises internal heat, and does not register any other dirty action.
- Promotion eligibility and chance are pure functions with the gates above. One scripted year with a forced career roll promotes when eligible and the roll succeeds.
- Encode and decode `LawEnforcementState` without touching the career stream.

## Out of scope for this slice

DEA, FBI, SWAT, and any specialization picker. Cartels and any target above notoriety 28. Arresting or naming the hidden boss. Dirty actions other than Look the Other Way. Coworker personalities, favor repayment scenes, and firing or arresting the player for internal heat. Fame Web writes, adult-child stories, and a resilience toggle. Binding a case to `CriminalPathState`. Diamond outcomes.

---

# Slice 2 — DEA Drug Cases (COMPLETE)

**Status:** Complete 2026-10-19. Console-tested by `LawEnforcementDEATests`.  
**Playable bar:** A cop who has closed one street case and reached the stored specialization rank can open one drug crew, learn supplier, stash, and money path, run a buy-bust, and close that file. The close moves `WorldState.drugPressure`. A separate crime life with an active drug enterprise reads that same number as heat. The Work glance stays the four existing metrics.

## What this slice is

One drug case on the police career that already exists. Gather, sting, arrest, flip, and raid stay the Slice 1 actions and the Slice 1 formulas. They run on the active file, street or drug. The new operation is Run the Buy-Bust. Look the Other Way stays the only dirty action and still cannot pass dirty tier 1.

There is no second career and no picker. FBI and SWAT stay a locked inspect line. Push the Informant is not in this slice. The flip action is already the informant pressure.

## Seam

Join still requires `criminalPath == nil`. One life cannot be a cop and a criminal. Slice 1 left room to bind a case file to the player's `CriminalPathState`. This slice does not.

The shared number is `WorldState.drugPressure`, 0...80, start 46. Old saves decode it as 46. The cop moves it by buy-bust and by closing the drug case. The crime yearly path reads it when the player is not a cop and `drugEnterprise.active` is true. A cop's close is not visible inside a crime life, and a crime life does not move the number. Tests cover the two sides on separate constructed states.

`WorldState` still has no gang catalog. Harbor Step is an LE case file, same as East Yard.

Street files stay clamped at notoriety 28. Drug files clamp at 42. Nothing in this slice is a cartel.

Year memory uses the year bullet the career tick already merges into the age-up record. `SilentYearEngine.note` gets one fallback line, used only when that function would otherwise return its generic shape line. There is no `DomainNote`, `ActionChoiceID`, or `InstantReactionCoordinator`. New actions are `ActionID`s. Rolls stay on the career stream. Chance stays clamped 8...88. Success is `roll <= chance`. Integer division. No Grounded or Resilient mode.

No new production Swift file. Extend `LawEnforcementState.swift`, the action registry and cadence, the domain command path, the Work police section, `WorldState`, `LifeState` save version, `LifePersistence`, `CrimeSystem.resolveYear`, and `SilentYearEngine`.

## State

`LECaseKind`: `street`, `drug`. Missing keys decode as `street`.

`LECaseFile` gains:

- `kind`, default `street`.
- `knownFacts`: case-level `"supplier"`, `"stash"`, `"moneyPath"`. Empty until study earns them. Street files never receive these three.
- `successfulBuyBusts`, start 0.

`LawEnforcementState.workedDrugCase`, start false. Set true when the drug case is opened. This is the silent-year flag, not a second rank.

`WorldState.drugPressure`, start 46. Clamp 0...80 on the world. Cop reductions floor at 8. Cop increases cap at 80.

`LECaseFile.clamp` branches on kind. Street notoriety caps at 28. Drug notoriety caps at 42. Heat, trust, knowledge, and member caps stay as in Slice 1.

Persistence is save version 54. Migration case 53 records that v54 adds `drugPressure` and drug-case fields, and does not consume RNG.

## Unlock and the seeded crew

**Open a drug case** (`openDrugCase`), once ever. No roll.

Available when rank has reached `specializationUnlockRank` (`detective` with `academyBoost`, otherwise `sergeant`), `closures >= 1`, and no drug case exists. An officer cannot open it.

Freezes the active file, appends Harbor Step as the active case, sets `workedDrugCase`, and sets `actedThisYear`. Does not spend `switchStreetCase`. The case cap is still 4. Join already holds two street files, so Harbor Step is the third.

`switchStreetCase` is unchanged. It freezes the active file and activates the first frozen file, which returns the player to the street case they froze. Knowledge stays on both.

Harbor Step — kind `drug`, notoriety 32, heat 16, organization trust 58. `drugPressure` is not copied onto the file.

| Member | id | Role | Loyalty | Flip difficulty | Starts as |
| --- | --- | --- | --- | --- | --- |
| Marisol Vega | harbor-marisol | street | 44 | 30 | suspected |
| Drew Patel | harbor-drew | street | 58 | 37 | hidden |
| Chris Lang | harbor-chris | street | 74 | 45 | hidden |
| Helen Briggs | harbor-helen | lieutenant | 68 | 52 | hidden |
| Unidentified senior | harbor-boss | hidden boss | 84 | 82 | hidden |

Flip difficulty is the Slice 1 formula. Supplier, stash, and money path start unknown. No second drug crew, and a closed drug case is not replaced.

## Drug facts

Gather Evidence and Set a Sting remain the only study actions. On a drug file, after the Slice 1 member refresh:

- At 3: the file learns `supplier`.
- At 5: the file learns `stash`.
- At 7: the file learns `moneyPath`.

Member loyalty, flip, lieutenant, and boss rules are unchanged. Hidden bosses still cannot be arrested or flipped. Inspect prints each drug fact only when `knownFacts` contains it. Otherwise `Unknown`.

## Run the buy-bust

`runBuyBust`, 1/year. Not a study action. No experience on failure.

Requires the active file to be `drug`, case knowledge ≥ 30, and `supplier` known. A street file refuses it. A refusal does not roll and does not consume the annual window. A failed roll does.

`stashTerm` is 8 when stash is known, otherwise 0.  
`moneyTerm` is 6 when money path is known, otherwise 0.  
`pressureTerm` is `drugPressure / 10`.  
`chance = 40 + skill/4 + caseKnowledge/5 + stashTerm + moneyTerm - notoriety/4 - pressureTerm`.

At skill 22, knowledge 30, notoriety 32, and pressure 46, the base before the two fact terms is 39. Stash adds 8. Money path adds 6. Pressure contributes 4.

- Success: case knowledge +14, target heat +6, public trust +5, trauma +3, experience +1, `successfulBuyBusts + 1`, `drugPressure - 6` (floor 8). If stash is still unknown, learn it. The buy reveals the handoff.
- Failure: target heat +12, trauma +6, public trust −4, health −4, `drugPressure + 4` (cap 80). No experience.

Outcome text includes the chance, `stash known → +8` or `stash unknown → +0`, the same pair for money path, and `pressure 46 → −4`.

Buy-bust does not arrest anyone. Arrest, flip, and raid on Harbor Step keep the Slice 1 rules and do not move `drugPressure`.

## Close and the world number

Street close, cold, years-open, promotion, trauma, and internal-heat rules are unchanged.

A drug file closes when `supplier` and `stash` are known, `successfulBuyBusts >= 1`, and the lieutenant is not hidden. Then `closures + 1`, public trust +8, `careerReputation + 6`, `specialMomentum + 4`, trauma +2, status `closed`, `drugPressure - 12` (floor 8). Bullet: "You worked the drug cases. The street supply got thinner."

If a frozen street file exists, it becomes active. The drug file stays closed. `openDrugCase` does not offer a second crew.

`drugPressure` moves only on buy-bust success, buy-bust failure, and this close. Look the Other Way does not move it.

## Crime side

`CrimeSystem.resolveYear`, when `lawEnforcement == nil` and `criminalPath.drugEnterprise?.active == true`:

`heat += drugPressure / 20`. At the default 46 that is +2. Note: "Buyers are nervous. Someone is working the supply."

That heat is the disruption. The next `manageDrugEnterprise` already folds heat into risk through `path.heat / 7`. This slice does not change the payout formula and does not roll the action stream.

`LawEnforcementSystem.drugPressureHeat(_:)` returns `pressure / 20`. The crime year calls that function. The test checks the function, not the rest of the crime year.

## Glance, inspect, silent year

The Work glance stays rank, case knowledge, trauma, internal heat, and public trust.

Inspect on a drug file adds the line "Drug crew", the world pressure, and supplier, stash, and money path as known or unknown. The open action appears when the unlock is met. Buy-bust appears when Harbor Step is active and the command is legal. The locked line becomes "FBI and SWAT stay closed." DEA is no longer listed there once this slice exists.

`SilentYearEngine.note` returns "You worked the drug cases. The year was quieter than the file." only as the fallback it uses when no partner, cash, health, work, family, stability, or play line matched, and `workedDrugCase` is true.

## Console tests

`LawEnforcementDEATests`, constructed state, no UI required.

- `openDrugCase` is refused for an officer, and for a sergeant with `closures == 0`. The career stream does not move. Join is still refused when `criminalPath` exists.
- A sergeant with `closures >= 1`, or a detective when `academyBoost` is set and that rank is the unlock, seeds Harbor Step active at notoriety 32, freezes the street file, leaves `drugPressure` at 46, and sets `workedDrugCase`.
- Three gathers on Harbor Step reveal supplier and not stash. Two more reveal stash. Two more reveal money path. The same gathers on East Yard add none of those three facts.
- Buy-bust is refused before supplier is known and does not consume the window. With the numbers above, knowing stash raises the chance by 8 and knowing money path raises it by 6. Roll 1 succeeds: pressure 40, `successfulBuyBusts` 1, stash learned if it was missing. Roll 100 fails: pressure 50, and the next call in that age is refused.
- A constructed drug file that already has supplier, stash, one successful buy-bust, and a visible lieutenant closes on the year tick. Pressure drops by 12 from the value before the tick. The bullet is present. The frozen street file is active. No second drug file is created.
- Street clamp still cuts notoriety to 28. Drug clamp cuts 50 to 42.
- `drugPressureHeat(46) == 2`. Encode and decode of `drugPressure` and a drug `LECaseFile` leaves the career stream and `worldRandom` unchanged.

## Out of scope for this slice

Push the Informant. A second drug crew. Cartels and any notoriety above 42. Arresting or naming the hidden boss. Binding Harbor Step to `CriminalPathState` or to `DrugEnterpriseState`. Letting one life hold both careers. FBI, SWAT, and a specialization picker. Any dirty action besides Look the Other Way. Fame Web writes. Family stories. A resilience toggle. Diamond outcomes. Coworker personalities, favor repayment, and losing the job to internal affairs. A new production Swift file. A permanent doc under `Documentation/`. A session markdown file.

---

# Slice 3 — Dirty Path (COMPLETE)

**Status:** Complete 2026-10-19. Console-tested by `LawEnforcementDirtyPathTests`.  
**Playable bar:** Look the Other Way stays the gateway. Take the Cut, Tip the Target, and Run Protection unlock one tier at a time. Each one raises internal heat. A dirty year can put internal affairs on the file. The job is not lost. No new save fields. Version stays 54.

Look the Other Way is unchanged except it no longer pulls a higher tier back down to 1. `dirtyTier` clamps at 4. None of these actions grant experience or move `drugPressure`. A failed roll still advances the tier. A refusal does not.

**Take the cut** (`takeTheCut`), 1/year. Requires dirty tier ≥ 1.

`chance = 52 + skill/5 - internalHeat/6 - notoriety/5`. At skill 22, heat 8, and notoriety 14, that is 53.

- Success: cash +800, internal heat +10, public trust −3, organization trust +6, target heat −4, tier becomes at least 2.
- Failure: internal heat +14, public trust −6, trauma +4, no cash, tier becomes at least 2.

**Tip the target** (`tipTheTarget`), 1/year. Requires dirty tier ≥ 2.

`chance = 46 + skill/4 - organizationTrust/8 - internalHeat/8`. At skill 22, trust 52, and heat 18, that is 43.

- Success: case knowledge −8 (floor 0), target heat −10 (floor 0), organization trust +8, public trust −6, internal heat +12. The suspected street member with the highest loyalty goes hidden. Ties keep the earlier member. Tier becomes at least 3.
- Failure: internal heat +16, public trust −8, trauma +4, organization trust +6, target heat +6. Nobody hides. Tier becomes at least 3.

**Run protection** (`runProtection`), 1/year. Requires dirty tier ≥ 3.

`chance = 40 + skill/4 + organizationTrust/10 - notoriety/4 - internalHeat/5`. At skill 22, trust 58, notoriety 14, and heat 20, that is 43.

- Success: cash +500, organization trust +10, public trust −8, internal heat +14, target heat −8, trauma +2, tier becomes 4.
- Failure: trauma +6, health −4, public trust −10, internal heat +18, target heat +8, tier becomes 4.

The Work glance stays the four existing metrics. Inspect adds "Dirty tier N". The three actions appear on the case file only after their tier is reached.

A dirty year skips the internal-heat decay of 3. Heat still at 40 or more adds "Internal affairs has a file" and public trust −2. The career level does not change.

Out of scope: a fifth dirty action, joining the crew, binding the file to `CriminalPathState`, Fame, family stories, and firing the player.

---

# Slice 4 — FBI and SWAT (COMPLETE)

**Status:** Complete 2026-10-19. Console-tested by `LawEnforcementBranchTests`.  
**Playable bar:** At the specialization rank, open Meridian and North stair on the same police file. Surveillance builds the wire and the pattern. A breach uses a coworker and can close the stair the same year. Meridian closes only after two years with both facts and case knowledge 50. Save version is 55.

Both branches are case files on the existing police career. They are not a second career, and they do not require a street closure. The rank gate is `specializationUnlockRank`: Detective with the academy boost, otherwise Sergeant. Each kind can be opened once. Opening one freezes the active file and does not spend the street-case switch. A drug case still requires a street closure.

The desk holds 6 files. East Yard, Lowline, Harbor Step, Meridian, and North stair fit together. A sixth open is refused with "The desk is full" so a seeded file is not dropped. Street replacement uses the same cap.

Notoriety caps: street 28, intelligence 36, tactical 36, drug 42.

**Meridian** (`meridian-wire`) is the intelligence file. Notoriety 24, heat 6, organization trust 40. Ruth Adeyemi is the suspected street contact. **North stair** (`north-stair`) is the tactical file. Notoriety 26, heat 18, organization trust 44. Vic Ramos is the suspected street contact. Flip difficulty stays loyalty/2 plus the role bonus.

**Run surveillance** (`runSurveillance`), 2/year, intelligence file only. It is a study action.

`chance = 62 + skill/5 - notoriety/5 - heat/8`. At skill 22, notoriety 24, and heat 6, that is 62.

- Success: case knowledge +10, skill +1, experience +1, trauma +1, public trust +1, target heat +1.
- Failure: case knowledge +3, trauma +2, internal heat +4. No experience.

Study count rises either way. On an intelligence file, study 2 learns the wire and study 4 learns the pattern. Those facts are not added to street, drug, or tactical files. Surveillance does not move `drugPressure`.

**Execute a breach** (`executeBreach`), 1/year. The active file must be tactical and case knowledge must be at least 15.

`chance = 34 + skill/4 + caseKnowledge/5 + support + sergeantGate - notoriety/4 - heat/8`. Raid support is +16. Any other coworker is +4. Sergeant adds +6, so the coworker gap stays 12. At skill 22, knowledge 15, notoriety 26, heat 18, and Reyes, that is 50.

- Success: arrest every suspected or identified street member. Arrest the lieutenant only if that lieutenant is already identified. The hidden boss is never arrested. Trauma +10, health −8, public trust +10, case knowledge +8, experience +1, successful breaches +1. A raid coworker is owed 10 favor.
- Failure: trauma +16, health −12, public trust −8, internal heat +6, target heat +10. Breaches stay the same. Nobody is arrested.

The year tick closes in this order: intelligence, tactical, drug, street, then cold.

An intelligence file closes when the wire and the pattern are known, case knowledge is at least 50, and `yearsOpen` is already at least 2. Two street arrests do not close it. Effects: closures +1, public trust +4, career reputation +6, special momentum +4, trauma +1. Bullet: "The wire held. Meridian is in the file." The first frozen file becomes active. No replacement crew. `drugPressure` stays put.

A tactical file closes the same year a breach has already succeeded (`successfulBreaches` at least 1). It does not wait on `yearsOpen` or a visible lieutenant. Effects: closures +1, public trust +6, career reputation +6, special momentum +4, trauma +4. Bullet: "North stair is clear." That public trust is separate from the breach action's +10. No replacement crew. `drugPressure` stays put.

Inspect drops "FBI and SWAT stay closed." Before the rank is reached it says "FBI and SWAT open at {rank}." An intelligence file shows the wire and the pattern. A tactical file says "Tactical case." The glance card is unchanged. Offers add "Open an intelligence case", "Open a tactical case", "Run surveillance", and "Breach with {coworker}".

Save version 55 adds `successfulBreaches`. A missing key decodes as 0. Migration does not roll RNG.

Out of scope: cartels and notoriety above 42, arresting or naming the hidden boss, binding a file to `CriminalPathState` or `DrugEnterpriseState`, a fifth dirty action, losing the job to internal affairs, Fame, family stories, Diamond, and coworker personalities.
