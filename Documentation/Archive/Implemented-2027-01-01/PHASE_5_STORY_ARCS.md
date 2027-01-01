# Phase 5 — Original cross-domain story arcs

## Content

Three original arcs add six yearly storylets with fifteen choices.

| Arc | Opening eligibility | Decisions and consequences |
| --- | --- | --- |
| Promotion and care | Normal or part-time office, trades or care-service work at entry or established level, performance at least 60, caregiving load at least 30 | Pursue promotion, negotiate flexibility, or protect care time. Choices change career progress, workload, burnout and family care load. |
| Debt and household trust | Partner present, at least $10,000 in non-mortgage debt, financial stress at least 35 | Share the budget, pay available cash toward debt, or defer the conversation. Choices change debt, stress and partner trust. |
| Retirement and identity | Retired and age 60 or older | Mentor, offer advice, or protect unstructured time. Choices shape mentoring, workload, rest and personality development. |

Each opening can be resolved once per life. The chosen branch and age are saved. A follow-up becomes eligible after two years and is presented ahead of random storylets when its original context still applies. A higher-priority yearly event can delay it. Promotion follow-ups require employment in the same career track. Debt follow-ups require the same partner start age.

Story decisions apply domain-owned adjustments and use the existing stat, finance and partner effect paths. Debt payments use the debt-payment transaction and cannot exceed available cash. Selected decisions open bounded life threads. Existing saves without arc records load with an empty list.

## Validation

Tests exercise every opening and follow-up choice, pending-event and arc save round trips, eligibility, repeat suppression, partner changes and seeded selection. Five-year simulations cover 18 constructed lives across six play styles. A simulator UI test checks the promotion choices and return to play. These checks do not replace a manual full-life playthrough.

## Playtest still needed

Review the arcs in normal, hybrid-career and late-life play. Check that the opening is discoverable, the follow-up reads naturally, choices remain legible on the life-moment sheet, and a complete life remains within the 30–45 minute target. Physical-device UI readability and play duration remain unmeasured.

## Verification results

- All 443 iOS unit tests passed.
- The promotion and care simulator UI journey passed, including all three choices and return to play.
- Five-year seeded simulations covered 18 constructed lives across six policies.
- The three-run Release host performance comparison passed after a retry. The earlier run overlapped simulator startup and exceeded several baseline comparison thresholds. All absolute budgets passed.
- The manual full-life duration target and physical-device readability remain unverified.

## Sprint validation

- The final iOS simulator unit run passed 443 tests across 25 suites.
- The promotion and care story UI test passed. Career navigation, promotion, asset confirmation, graduation, partner confrontation and economy review journeys also passed on simulator, with navigation tests rerun after correcting accessibility queries and handling queued decisions.
- The feature integration audit passed all 18 checks.
- The Release host performance gate passed three runs. Median p95 was 0.203 ms for actions and 0.334 ms for yearly ticks. These are host probe results.
- Baseline fixes covered decision commitments, vehicle repair availability, and conversion of nested asset valuations in legacy saves. Updated tests cover queued yearly choices and current career funding requirements.

Physical-device Release traces, manual full-life play duration and a two-second readability audit remain unverified.
