# Activities Phase 6 — content scale-out

Phase 6 adds 30 registered optional actions in eight categories, including three
new populated destinations: Travel & outings, Community, and Lifestyle & care.
The existing career and legal routes remain authoritative.

| Category | New actions |
| --- | --- |
| Leisure | Read for pleasure, video games, puzzles, movie at home |
| Social | Social meetup, group games |
| Wellness | Walk, run, lift weights, yoga, meditate |
| Creative pursuits | Draw and paint, write for fun, photographs, play an instrument |
| Learning | Language study, library, online workshop, documentary |
| Travel & outings | Cinema, concert, museum, day trip, weekend break |
| Community | Volunteer, cleanup, donate |
| Lifestyle & care | Haircut, personal care, wardrobe |

## Cadence and ownership

Fitness, recreation (including creative hobbies) and learning each have a
readiness-dependent, seeded 1–4 commitment window. The repeat scale is
100%, 60–85%, 25–55%, and 0–30% for positive rewards. Existing Exercise and
Pursue a hobby share their respective windows with the expanded routes.
Outings, community (including the new social experiences) and personal care
each permit one commitment per age. All share the existing positive reward
ledger: health and play 14, looks 5, love 3; new content also caps learning
(school stat) at 6 and reputation at 3. Actual accepted rewards count; losses
do not refill the allowance. Exact capacity and sampled rewards are not shown.
Canonical action usage, the same activity ledger and seeded RNG persist
together. Save schema 66 preserves existing v65 commitments.

New content uses existing generic stats, health and optional-purchase
settlement. Paid actions require cash for the maximum price and display a
price range; the weekend break opens a confirmation preview. Free activities
offer alternatives to spending. Weekend breaks and donations are adult-only;
strenuous exercise requires physical wellbeing. Pending decisions, recovery
and incarceration retain existing restrictions. No new occupation, asset,
credential, NPC relationship or pet lifecycle is fabricated. Leisure music
does not replace the Phase 5 independent music route; recreation remains
separate from durable recreational sport and independent career entry.

## Verification

Coverage added for all 30 actions, category switching, bounded rewards,
financial and chapter restrictions, ordinary aging, save round trips and a
v65 migration. Simulator tests cover price visibility and shared exhaustion.
Broader human play, device Release responsiveness and accessibility remain
release gates. Results are recorded below as checks complete.

### Results — December 30, 2026

- Feature integration audit: **40/40 passed**, including all 30 fresh
  routes, 64 category-switching lives (509 new commitments, all within
  ceilings), and all eight expanded categories observed in 24/24 ordinary
  five-year lives.
- Seeded playtest: **240/240 completed**, replay matched, required authored
  and connected story opening/follow-up coverage passed.
- Focused iOS simulator: **9/9 passed**, including the new cost/exhaustion UI
  test, previous category navigation, migration and cadence tests.
- Performance gate (three optimized host runs): measured 14,500 action
  samples/run, versus 11,500 before the expansion. Median p95:

  | Path | Immediately before Phase 6 | Phase 6 |
  | --- | ---: | ---: |
  | Action | 0.226 ms | 0.236 ms |
  | Year | 0.388 ms | 0.371 ms |
  | Ordinary year | 0.405 ms | 0.348 ms |
  | Local JSON save | 4.077 ms | 3.986 ms |
  | Local JSON load | 2.503 ms | 2.466 ms |

  The recorded relative-baseline gate still fails local JSON save and load
  (recorded p95 baselines 2.180 and 1.540 ms). Both were already failing
  before expansion; the before/after sample mixes differ for action
  latency and the host timings are not physical-device evidence.
  Existing compiler warnings remain. Do not rebaseline away these failures.
