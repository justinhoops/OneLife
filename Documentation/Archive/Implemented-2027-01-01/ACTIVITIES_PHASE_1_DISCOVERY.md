# Activities Phase 1 — discovery hub

Status: Implemented; focused integration and simulator verification passed (2026-12-30).

## Changes

- Activities now opens a category index with Fun and Happiness, up to three
  existing suggestions, and a focused list of actions per category. It keeps
  the Life Dossier design and existing Age Up placement.
- Initial categories are Leisure, Social life, Crime & trouble, Fitness &
  wellness, Learning & skills, Side income and Creative projects (when the
  current career supports projects). Incarceration exposes the prison detail
  instead of ordinary activities; active health recovery narrows the hub to
  stabilizing activities. Unimplemented categories are not shown.
- `ActivityCatalog` is presentation-only. `ActivityRoute` refers to existing
  registered action IDs or canonical detail routes; it does not own simulation
  state or action execution. The same request, availability, feedback,
  persisted repeat counts and random streams apply across entry points.
- Social focus and optional previews are located inside the category.
- Crime & trouble and Creative projects reuse the existing WorkDetailView
  sections instead of copying their controls or domain logic. The previous
  career routes remain available. The Activities crime route redirects to
  prison detail when incarceration begins.
- Fixed an existing contextual-action integration defect: creative project
  start/release requests were not accepted by the no-target availability gate.
  The creative owner now validates career support, capital, readiness, pending
  decisions and restrictions. Failed transitions reject the candidate state
  instead of committing a no-op; the same gate serves both entry points.
- No new activity rewards, skill models, career opportunities, save format,
  or cadence/balance rules were introduced. Hobby-level music and adult sports
  still require later owner-specific slices.

## Verification

- Production-code host feature audit: 25 passed, 0 failed. New checks cover
  category relevance, repeat/seed parity, missing social targets, prison and
  recovery routing, pending decisions, typed crime repeat limits, and the
  creative-project start/release lifecycle.
- Natural seeded playtest: 240/240 lives completed, deterministic replay
  matched, all six connected stories and follow-ups observed.
- iOS simulator build succeeded through XcodeBuildMCP. First focused UI run
  caught a category container identifier overriding its row identifiers;
  removed the container identifier and reran the focused tests: all three
  passed (focused crime/fitness navigation, personality preview, and
  preview-to-action feedback with shared lifecycle/navigation).
- The complete unit/UI suite was not rerun; the focused UI run compiled the
  test targets. Physical-device ergonomics and accessibility remain separate
  human checks.

Next: [adaptive activity cadence](../../Working/ACTIVITY_CADENCE_IMPLEMENTATION.md), beginning
with narrowly scoped fitness and leisure pilots. Do not broaden the reward
rules until the discovery hub's UI verification is complete.
