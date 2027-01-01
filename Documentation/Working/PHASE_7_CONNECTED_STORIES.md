# Phase 7 — Connected stories

Six original two-part stories connect existing systems through decisions and later consequences.

| Story | Opening requires | Follow-up |
| --- | --- | --- |
| Care at Work | Employment and dependents | A demanding assignment returns after two years while the same career track remains active. |
| Household Balance | A partner and debt | The shared budget returns after two years with the same partner. |
| Health and Work | Employment and a chronic condition | The work schedule returns after two years while the same condition remains. |
| Property Budget | Property ownership | Ownership costs return after three years while the original property is held. |
| School Identity | School attendance and a school stat of at least 60 | An earlier decision is revisited after three years. |
| Retirement Connection | Retirement | A new routine is revisited after two years while retired. |

## Integration

[ConnectedStories.json](../../OneLife/ConnectedStories.json) contains the openings, follow-ups, choices and decision-specific follow-up text. The shared life-moment sheet presents them. Each opening is offered once per life, with at least three years between connected openings. Existing recovery and milestone events retain priority. An eligible follow-up waits until a yearly event slot is available.

The saved record retains the first choice, decision age and relevant context. A follow-up is shown only while its context and eligibility remain valid. A lost context may leave a story unresolved. Domain adjustments use the existing owners, and ordinary stat and partner effects use the existing choice pipeline. The pack does not introduce new actions or simulation mechanics.

## Verification

Unit tests cover all opening and follow-up branches, pending-choice saves, legacy saves and continuity. The seeded playtest reports connected openings, choices and follow-ups separately.

```sh
bash Scripts/run_seeded_playtest.sh /tmp/onelife-connected.json
bash Scripts/run_feature_audit.sh
```

Review natural exposure and full-life readability in playtesting. Physical-device accessibility and timing remain release checks.

## Verification results

The iOS unit suite passed 476 tests across 33 suites. The feature audit passed 18 checks.

The 30-seed, eight-policy cohort completed 240/240 lives and matched its replay. All six stories appeared, with all three opening choices represented for each.

| Story | Openings | Follow-ups |
| --- | ---: | ---: |
| Care at Work | 45 | 45 |
| Household Balance | 17 | 15 |
| Health and Work | 84 | 66 |
| Property Budget | 90 | 90 |
| School Identity | 129 | 129 |
| Retirement Connection | 43 | 34 |

The default cohort gate checks that every connected story has a natural opening and follow-up. These counts are simulation evidence for the current policies, not measured player frequencies.

## Performance evidence

Three Release host runs passed the absolute budgets. Median p95 was 0.377 ms for yearly ticks and 0.209 ms for event selection. The comparison against the recorded baseline failed for local JSON save and load at 3.001 ms and 2.297 ms respectively, compared with 2.180 ms and 1.540 ms.

The old baseline probe predates the current history archive. In the current long-life fixture, the archive occupied about 35 KB and connected story records about 0.3 KB. A control run with the connected pack disabled still used about 29 KB for the archive and showed slower persistence. The baseline comparison remains open until a comparable archived-life baseline or a persistence improvement is reviewed.
