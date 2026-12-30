# Sprint 6 save and replay evidence

## Scope

The [seeded playtest](PHASE_6_SEEDED_PLAYTEST.md) checks natural story discovery and completion. The complementary save gate writes each life to a temporary local file after 20 years, reloads it, and compares every subsequent year with the uninterrupted life.

```sh
bash Scripts/run_seeded_playtest.sh /tmp/onelife-seeded-playtest.json
ONELIFE_RELEASE_REPORT=/tmp/onelife-save-replay.json bash Scripts/run_release_playtest_gate.sh
```

The save gate uses three seeds per origin and five policies by default. Set `ONELIFE_RELEASE_SEEDS` to change the seed count. It checks terminal completion, year advancement, cash, pending choices, duplicate arcs, save equality and continued replay. Its report includes quiet streaks and repeated yearly headlines. These are signals for review and have no automatic quality threshold.

## Findings

An unassigned career track was gaining a default occupation when loaded. Career saves now explicitly encode an unassigned occupation. Older saves without the key retain the catalog fallback. Regression tests cover both cases and chunked simulation policy timing.

The [save replay report](ReleaseSaveReplayReport.json) covers 45 completed lives, 45 successful disk round trips and 45 matching continuations. The separate natural-discovery cohort completed 84 lives and reached all three story arcs and their follow-ups.

## Verification

- 447 iOS unit tests passed across 27 suites.
- All 18 feature integration checks passed.
- The three-run host performance budget gate passed. Yearly tick median p95 was 0.347 ms.
- The comparison against the Phase 4 baseline flagged local JSON load twice. Median p95 was 1.874 ms on the recheck versus 1.540 ms in the baseline. The current long-life fixture reached 73,221 bytes at age 76; the earlier recorded fixture reached 58,729 bytes at age 67. The workloads differ, so the size change is a possible contributor and does not establish the cause.

The baseline comparison remains open. Measure equal-age, equal-size fixtures before attributing the load difference to decoding. Physical-device Release traces, manual play duration and accessibility readability remain unverified.
