# Decision log

These entries summarize documented contracts and observable implementation. Dates are omitted where the original decision date is not established.

| Decision | Rationale and tradeoff | Evidence |
| --- | --- | --- |
| Separate aggregate state from domain systems | Keep domain rules local while the simulator owns interaction and persistence. Coordination remains explicit and order-sensitive. | [Architecture](Architecture.md), [CODEX](CODEX.md) |
| Use registered yearly adapters at checkpoints | Stable IDs and dependency validation allow incremental extension. Built-in phases still require explicit integration. | [LifeSystems](../OneLife/LifeSystems.swift) YearlyDomainRegistry |
| Split random streams and persist their positions | Inspection and unrelated domains should not perturb gameplay. Rule changes can alter replay trajectories across versions. | [LifeState](../OneLife/LifeState.swift), [SeededRandom](../OneLife/SeededRandom.swift) |
| Settle property around finance | Finance owns cash settlement while assets own mortgage and property state. Ordering requires receipt handoff and an activation recheck. | [PersistentSituations](../OneLife/PersistentSituations.swift) resolveCore |
| Bound repeated activities | Diminishing returns and shared reward caps reduce farming without a global energy meter. Owner-specific risks and costs still apply. | [Activity cadence plan](Working/ACTIVITY_CADENCE_IMPLEMENTATION.md) |
| Keep authored content in local resources | Stable IDs, validation and persisted choices support reproducible story arcs. New content still needs natural exposure checks. | [Connected stories](Working/PHASE_7_CONNECTED_STORIES.md), [LifeContentPack](../OneLife/LifeContentPack.swift) |
| Use fictional local economic parameters | City and state settings vary budgets without live data. Existing loans retain their terms when residence changes. | [G2](Archive/Implemented-2027-01-01/GEOGRAPHY_G2.md) |
| Preserve a compact UI shell | Progressive disclosure supports one-handed play. Deeper domain controls need discoverable routes. | [CODEX](CODEX.md), [Activities UI refinement](Working/ACTIVITIES_UI_REFINEMENT.md) |
