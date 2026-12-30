# Phase 7 — Event expansion and delivery

## First batch

[DomainEvents.json](../../OneLife/DomainEvents.json) adds 24 original storylets, four each for career, finance, family, relationships, health and assets. Each has three choices, stage and state eligibility, and a six-year repeat spacing. Property and vehicle events require ownership.

The pack uses the existing life-moment presentation. Choices can carry bounded career, care-load and financial-stress adjustments. The owning systems apply those changes. Existing stat and partner effects remain available. Optional purchases use the existing affordability check. Vehicle service targets the most worn owned vehicle, using the asset system’s routine maintenance cost and condition change.

The personality pack retains its separate pivotal-event limit. Domain events share the normal selection pool and do not consume that limit. Pack validation checks choice IDs, bounds and career prerequisites. Duplicate IDs across bundled packs are rejected at startup.

## Authoring

Add a storylet to DomainEvents.json using an existing predicate and choice ID. Use `requiredDomainStates` and `forbiddenDomainStates` for context. Set `domainAdjustment` only for supported bounded changes. A `vehicleAction` of `service` requires `ownsVehicle` and uses the asset system’s maintenance price. Career adjustments require `employed`. Keep choice detail accurate about the consequences. New mechanics still need an owner and a typed effect before content can use them.

## Verification

Run the iOS unit suite and the feature audit. The domain-pack tests cover resource loading, unique IDs, eligibility, selection after the personality cap, bounded effects and pending-choice save round trips.

```sh
bash Scripts/run_feature_audit.sh
bash Scripts/run_seeded_playtest.sh /tmp/onelife-phase7.json
```

The default cohort now uses 30 seeds across eight policies. The larger sample preserves natural follow-up coverage as the event pool grows. Vehicle ownership is not pursued by the current policies, so vehicle events have fixture coverage.

## Next slice

The six data-driven, persisted arcs are now documented in [Connected Stories](PHASE_7_CONNECTED_STORIES.md). Expand the library with more specific domain conditions and outcomes after reviewing event frequency and human readability. Full-life timing and physical-device accessibility remain human release checks.

## Verification results

- 457 iOS unit tests passed across 28 suites. A focused simulator UI test opened a domain-pack event, displayed all three choices, and returned to play.
- The feature audit passed 18 checks.
- The final 240-life cohort completed and replayed its sample successfully. It encountered 22 of 24 new events. The two vehicle events require ownership and have fixture coverage.
- Existing arcs remained discoverable, with 28 promotion, 4 debt and 21 retirement openings. Their follow-ups appeared 28, 2 and 16 times respectively.
- A 96-life run missed the rare debt follow-up, which prompted the larger default cohort.

The second batch adds six connected arcs. See [Connected Stories](PHASE_7_CONNECTED_STORIES.md) for their continuity rules and verification.

The three-run Release host performance comparison passed against the existing baseline. Median p95 was 0.379 ms for yearly ticks and 0.210 ms for event selection. Physical-device responsiveness remains unverified.
