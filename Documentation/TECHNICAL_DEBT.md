# Technical debt and risks

This is a navigation list for future investigation. It is not an independent audit or a list of newly confirmed defects.

- **Integration breadth** — [Feature integration audit](Working/FEATURE_INTEGRATION_AUDIT.md) reports limited smoke coverage and a historical politics entry cost/order failure. Recheck current source and reproduce before proposing a fix.
- **Multiple command paths** — [LifeSimulator](../OneLife/LifeSimulator.swift) has registered, contextual, typed and specialized routes. Verify rejection, cadence, costs and feedback consistently across routes.
- **Large source files** — [EssentialLifeDomains](../OneLife/EssentialLifeDomains.swift), [LifeSystems](../OneLife/LifeSystems.swift) and [PersistentSituations](../OneLife/PersistentSituations.swift) contain many owners. Navigate by symbol and avoid broad rewrites.
- **Persistence evolution** — Version 72 combines explicit migrations with Codable defaults. Check old saves, queued choices and random streams when adding fields. See [save replay evidence](Working/PHASE_6_SAVE_REPLAY.md).
- **Activation and ordering** — A yearly activation snapshot can become stale within a tick. Property settlement explicitly rechecks state. Review other dependencies before adding phases or plugins.
- **Content and balance** — Natural exposure and constructed branch coverage answer different questions. Use [seeded playtest](Working/PHASE_6_SEEDED_PLAYTEST.md) and [connected stories](Working/PHASE_7_CONNECTED_STORIES.md) alongside human reports.
- **Documentation drift** — Older scope and roadmap sections describe prior phases. Prefer [current state](CURRENT_STATE.md) plus source.
- **Release proof** — Host timings do not establish device UI latency. Physical-device, accessibility and human-duration evidence remains separate.
