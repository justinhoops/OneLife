# Phase 6 — Full-life seeded playtesting

## Scope

Run ordinary generated lives through the production simulator, without injecting story eligibility fixtures. Compare seven play policies across balanced, academic and social origins. Seeds are shared across policies, and authored opening choices rotate by seed. Other events use the first available choice, matching the existing simulation policy. The action selection follows the simulator's policy driver. The family policy additionally pursues commitment, family planning and caregiving through available player actions.

## Run

```sh
bash Scripts/run_seeded_playtest.sh /tmp/onelife-seeded-playtest.json
ONELIFE_PLAYTEST_SEEDS=30 bash Scripts/run_seeded_playtest.sh /tmp/onelife-seeded-playtest-large.json
```

The default is 12 seeds and seven policies. The JSON includes per-life outcomes, event counts, opening choices, follow-ups, eligible years and condition counts sampled after yearly ticks. A nonzero exit indicates a blocked or unfinished life, a duplicate arc, replay mismatch, build failure, or missing arc coverage in a cohort of at least 12 seeds. The report preserves failures for inspection when available.

## Interpretation

Opening and follow-up counts describe natural exposure in this cohort. A follow-up can remain unresolved when the original context disappears. Repetition counts include all repeat occurrences within a life, including events that may intentionally recur. Inspect individual event IDs before treating repetition as a defect.

The runner is a correctness and discovery aid. It does not measure human play duration, comprehension, accessibility, or physical-device responsiveness. Review the report alongside manual full-life sessions and device testing before release sign-off.

## Findings and changes

The initial 72-life cohort completed with matching report replay. Only the retirement arc appeared, in 21 lives, with 17 follow-ups. Promotion had no eligible years because ordinary family care rarely reached the original threshold. Debt had eight eligible years and no openings in the random pool.

Promotion now recognizes dependent care or active caregiving. Eligible debt and promotion openings receive one-time priority after higher-priority yearly events and due follow-ups. The cohort also exposed school invitations after graduation. High-school storylets now require the high-school phase and adolescence.

## Verification

The final cohort covered 84 lives, with 12 seeds across seven policies. All lives completed and the replay report matched. Promotion opened in 11 lives and reached 11 follow-ups. Debt opened in 4 lives and reached 3 follow-ups. Retirement opened in 30 lives and reached 23 follow-ups.

The family policy develops work skill as well as pursuing family actions. Without that behavior the cohort did not reach the promotion eligibility threshold. The default gate requires at least one opening and follow-up for each arc when running 12 or more seeds.

The cohort reported 1,615 repeated event occurrences within lives. This is an aggregate count, not a count of defective events. Review the per-event distribution when investigating repetition.

The iOS unit suite passed 446 tests across 26 suites. Manual full-life timing, two-second readability and physical-device responsiveness remain unverified.

## Integration and performance

The feature audit passed 18 checks. The three-run Release host comparison failed the historical JSON-load regression threshold. The idle rerun measured yearly p95 at 0.345 ms and JSON load at 1.911 ms, against 0.331 ms and 1.540 ms respectively in the recorded baseline. Absolute budgets passed.

An isolated pre-Phase-6 copy produced a 58,948-byte terminal save at age 67 and a single-run load p95 of 1.524 ms. The current workload reached age 76 and 73,221 bytes. The larger payload is consistent with the load difference. A fixed-size or fixed-state benchmark is needed to separate serialization speed from life-length changes. The baseline and threshold were left unchanged.

The default cohort was subsequently expanded to 30 seeds and eight policies for Phase 7. The 84-life results above describe the earlier Phase 6 run.
