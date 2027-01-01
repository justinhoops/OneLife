# Activities Phase 3 — durable practice pilot

Date: 2026-12-30. Implemented; feature audit, focused iOS tests, seeded cohorts and host performance verification passed.

## Scope

The existing Athlete domain remains the owner of sports skill, form, coach
trust, consistency, injury exposure, team role and school sports history.
No new parallel athletics simulation, occupation or skill inventory is added.

Extra practice, Study the film and Strength work share one seeded annual
practice window across School, Fitness & wellness, and Learning & skills.
First commitment samples 1–4 opportunities from physical wellbeing, current
skill, consistency, athletic talent, injury pressure and burnout. Subsequent
stat changes, previews, reloads and route changes never reroll it.

- Practice immediately increases canonical AthleteState.skill when the
  character has room to grow. Repeated practice uses the existing cadence
  envelope (100%, 60–85%, 25–55%, 0–30%). Near the hidden potential ceiling,
  gains taper further; the accepted practice gain is limited to 10 skill
  points per age and cannot replenish after a setback.
- Form, coach trust and consistency improvements from practice use the same
  diminishing envelope. Physical health costs and strain risk do not.
  Film study does not add physical load, and its existing small academic
  benefit applies only once per age. Repeat influence, personality development
  and decision-signal rewards remain bounded to the first use of each route.
- Physical work is unavailable with very poor physical wellbeing or high
  injury risk. Film study remains an alternative outside active health
  recovery, prison or an unresolved decision. Body-protection actions retain
  their original separate recovery contract.
- Yearly AthleteSystem still resolves consistency, passive season experience,
  performance, injuries, team role, accolades and scouting interest. A window
  records that practice skill settled instantly, so season close no longer
  adds the same training gain again. Legacy midyear training settles via the
  old annual path. The window is cleared when the season resolves.
- Sport skill is visible on the existing athlete card and report, distinct
  from current form and hidden potential. The Activities wellness page links
  to the same report, including preserved school sports history after
  graduation. No attempt count, raw potential or exact per-tap prediction is
  displayed.

## Persistence and architecture

Save schema v63 adds optional AthletePracticeWindow: age, capacity and
accepted skill earned. Existing action-use records remain the only attempt
counter. The cadence system delegates sports readiness and skill settlement
to AthleteSystem, reusing its generic capacity and diminishing-scale helpers.
All work commits in the canonical candidate transaction. No new yearly
adapter or scan of inactive domains; athlete season close reads only its own
five used action IDs. Existing midyear saves with prior sports practice but
no window defer new practice rewards until next season and retain their
original annual progression. Migration never invents skill or consumes RNG.

## Verification

- Production integration: 32/32 checks passed, including a 64-seed comparison
  of readiness, mastery, physical-vs-film strain, generic reward caps and
  shared routes. In moderate readiness fixtures one practice averaged 5.05
  skill vs 8.42 from maximum practice (2.28 taps). All capacity values 1–4
  were observed.
- Full school careers: 24 seeds per strategy, real canonical sport selection
  at age 14 through ordinary Age Up and decisions, all 72/72 graduated.
  Players protected their body when risk reached 35 and the recovery action
  was available. Four years produced these averages:

  | Strategy | Graduations | Skill gain | Practice taps | Strain events (total) |
  |---|---:|---:|---:|---:|
  | One physical practice per year | 24 | 17.58 | 4.00 | 18 |
  | Max physical practice | 24 | 21.25 | 7.88 | 22 |
  | Mixed film and physical practice | 24 | 21.21 | 8.08 | 6 |

  One action per year remains viable. The mixed approach develops almost as
  much skill as repeated physical practice with substantially fewer setbacks.
  The fixtures are not human playtests.
- Whole-life seeded playtest: 240/240 completed, exact same-version replay;
  all existing connected story openings and follow-ups observed. The school
  athlete cohort separately exercises the new path.
- Focused iOS unit regression: 12/12 passed (five new practice tests, four
  prior cadence tests, three existing athlete tests). First UI test confirmed
  updated skill but exposed an inaccessible bottom Learning category. Added
  scroll clearance under the floating controls; the rerun confirmed visible
  skill growth and shared status across Activities categories. Both the new
  athlete flow and the previous preview/feedback Activities regression passed
  (2/2 UI tests).
- Three-run Release host performance gate passed all absolute and recorded
  baseline thresholds. Median p95: action 0.133 ms, year 0.228 ms, save
  enqueue 0.0057 ms, local JSON save 2.469 ms, load 1.484 ms. Baseline
  unchanged. The full unit/UI suite, physical-device profiling, accessibility
  review and human balance playtesting remain separate. Existing Swift
  actor-isolation warnings were not addressed.

## Deferred

Adult recreational sport, hobby-level music, pro/college sporting careers,
labels, tryouts, and offer acceptance/expiry still need their own owner
progression and opportunity contracts. Current college interest remains an
impression, not a job or scholarship offer. Next phase: consequential
activities, starting with existing crime and side-income owners.
