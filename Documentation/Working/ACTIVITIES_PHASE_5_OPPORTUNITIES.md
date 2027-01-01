# Activities Phase 5 — organic opportunities

Date: 2026-12-30. Implementation of cadence plan Phase E.

## Playable pathways

- Creative: make and share independent music from age 18. A basic home recording has no mandatory fee, develops a small persistent music skill and records an active
  year. The action is independent of employment and distinct from the
  professional creative-project portfolio. No music income or deal is
  guaranteed. One commitment per age.
- Fitness and wellness: play recreational sport from age 18. Persistent
  recreational experience starts with a bounded contribution from completed
  school sports, if any. Practice has a physical cost, a health gate and one
  commitment per age. An accepted club place improves future practice modestly.
- Income: the existing side-work years and completed commitments can qualify
  for a business opportunity. No duplicate finance progression.

## Discovery and decisions

The registered career-owned adapter runs after burnout, when relevant activity
history is recent or an offer is pending. It checks once per age, after normal
yearly processing, with a separate deterministic age-seeded stream. Eligibility
requires multiple active years, recent experience and relevant skill or paid
history. A single pending offer is persisted; candidates with previous missed
checks receive priority, and the third selected eligible check is guaranteed
to create an invitation. Offers expire after two ages, declines and expiry
trigger a three-year cooldown. Accepting consumes the specific offer ID.
There are no discovery buttons, repeated rerolls, or rewards for previewing.

Music and business invitations grant a one-use earned alternative entry gate
to the existing performance and entrepreneurship owners. Acceptance alone
never changes employment or grants money. Entry is separately explicit and
rechecks eligibility, including the original $10,000 founder capital. An
unemployed character who deliberately enters the career starts at entry level.
An amateur club invitation resolves one seeded tryout with success or failure;
successful selection earns a lasting club place, not a professional contract.
Existing special-career gates remain unchanged when no earned access exists.

## Persistence and presentation

Save schema v65 adds optional hobby and offer records; previous saves retain
their existing school athlete and side-work records, with no invented offers
or music history. The Activities home shows the pending offer and its expiry,
accept/decline and any earned career-entry actions. Category pages show
qualitative experience and active years. Typed transactions use canonical
availability and outcomes, with no new yearly simulation per hobby.

## Verification

Production integration audit: 37/37 passed. Natural cohort: 24/24 invitations
for each of music, sport and business (72/72 total) through ordinary age-up
and activity requests by age 25. Initial music results were 4/24 with a
mandatory recording fee; the free home-recording path corrected that access
barrier. Discovery, acceptance, decline, expiry, replay and duplicate rejection
passed. The first focused iOS run passed 5/5, including the invitation UI;
the final revision rerun passed 4/4 focused tests (three unit tests and the
invitation UI flow). Whole-life seeded playtest passed 240/240 lives with
matching same-version replay and all required story openings/follow-ups.

Release host performance: all absolute thresholds passed, but the recorded
relative baseline did not. The initial concurrent run and two isolated
three-run comparisons missed local JSON save/load; the last comparison also
missed ordinary-year event p95. Last median p95: action 0.226 ms, year
0.390 ms, ordinary-year event 0.391 ms, JSON save 4.222 ms, load 2.544 ms.
Unchanged benchmark save sizes and broadly slower host timings suggest host
conditions may contribute, but causation is not established. Baseline unchanged;
release performance remains open for controlled pre/post comparison. Human
balance, accessibility and physical-device Release evidence remain separate.

## Deferred

A professional athlete career does not exist yet; club tryouts are amateur.
A label development invitation grants performance entry, not a full label
contract/payroll simulation. Teen music, distinct adult sport disciplines,
additional content packs and a richer commercial offer catalog can be
expanded in later slices. Phase 6 focuses on activity content scale-out.
