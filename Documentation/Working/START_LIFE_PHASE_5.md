# Start Life — Phase 5: appearance and genetics foundation

## Scope
New random/custom lives persist a cosmetic appearance profile for the player and opening household. The Character Design sheet now supports a staged inherited-face variation, haircut, dye, glasses, reset, cancel and apply. Changing appearance leaves every other gameplay stream, household roster, cash and statistics unchanged. Random reroll creates a fresh life; editing its face does not. Player traits appear in the identity profile and household features in the expanded setup roster.

The Asset Factory is a separate project. Its conceptual images and draft studies are **not** approved runtime art. No production images were copied; while the approved catalog is absent, the game uses existing portrait placeholders and trait/swatches instead of pretending to render a face.

## Inheritance
AppearanceDNA persists head, eye, brow, nose and mouth variants, ordered skin palette, iris palette, natural hair color and freckles. Founders and child feature draws have independent deterministic seed lanes. The two latent biological parents are stable regardless of whether they reside in the starting household. Categorical traits select from either parent; skin palette blends within the parent's ordinal range. Full siblings share both founders, half siblings share resident parent A and a separate founder, and stepsiblings inherit from the stepparent and another separate founder. The guardian's biological link is unspecified and is not used to generate the player.

This is fictional visual resemblance, not medical genetics. Hair shape, dye and glasses are styling, not inherited. The parent profiles never change when the player rolls another inherited face. Aging currently derives silver natural hair at age 65 and marks at age 50 without mutating DNA. Angular glasses on a round head resolve to round frames, matching the Factory v1 compatibility constraint.

## Asset Factory runtime handoff
Matches the current Factory `face-front-v1` composition keys, layer order and stable source IDs. The Foundation-only `PortraitComposition` can be encoded as JSON with schemaVersion 1/templateID face-front-v1. The runtime loader accepts only a bundled JSON resource named `ApprovedPortraitCatalog.json` with this proposed minimal import schema:

```json
{"schemaVersion":1,"templateID":"face-front-v1","approvedSourceIDs":["face-front-v1-head-oval-bronze"]}
```

Approved transparent full-canvas layers must be added as asset catalog images under the `ApprovedPortraits/` namespace with names matching source IDs. The loader resolves the entire ordered composition or falls back (no partial faces). The actual Factory export format has not shipped yet; this is the game-side contract proposal, not an assertion that the Factory exports it. Do not place drafts into the approved namespace. The Factory and game must agree on final manifest/checksums and asset compatibility before release. No network/live image generation in the game.

## Persistence and remaining work
Save v70 adds optional appearance fields; preexisting saves retain absent/unknown appearance rather than silently inventing family DNA. Inherited traits are immutable; cosmetic styling and age-derived presentation do not alter them. Existing NPCs, future partners/children, explicit adoption, twin/lineage modeling beyond the opening roster, hair texture independent of styling, scars and granular age overlays remain future work. No live custody simulation is assumed. Factory layer imports and visual family-resemblance QA remain blocked by approved assets.

## Verification
Three focused simulation tests passed (200 seeded blended households and correct parent lanes, cosmetic edits isolated from gameplay, age-derived composition and layer IDs, exact save roundtrip, and version-69 migration). An iOS UI test selected Coils on a randomly generated life, applied the draft, started the game, relaunched, and verified the persisted hair style in Identity. Four targeted tests passed in total. The host debug probe compiled and ran; a full regression suite/Release performance gate and physical-device trace were not run for this phase.

Final simulator build succeeded after the palette, family-preview and empty-catalog fallback refinements.
