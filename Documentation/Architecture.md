# Architecture

## Ownership

[LifeState](../OneLife/LifeState.swift) is the aggregate Codable value. It holds character, domain states, queues, histories and random streams. Domain-specific state also lives in [EssentialLifeDomains](../OneLife/EssentialLifeDomains.swift), [AssetState](../OneLife/AssetState.swift), [WorldState](../OneLife/WorldState.swift), [LegalState](../OneLife/LegalState.swift) and [PrisonState](../OneLife/PrisonState.swift). Some shared stats and cash live on the aggregate.

[LifeSimulator](../OneLife/LifeSimulator.swift) is the observable player-facing mutation boundary. It checks availability, sequences transactions, publishes outcomes and queues saves. Domain systems calculate transitions. The manifesto calls this role GameState, but the implementation uses LifeState and LifeSimulator. Verify actual mutation paths before changes.

## Yearly path

- LifeSimulator.ageUp() guards pending choices, terminal state and recovery, then calls YearlyTickCoordinator.resolveCore in [PersistentSituations](../OneLife/PersistentSituations.swift).
- Core increments age, resolves world, education, athletics, progression, career and enterprise, criminal legal work, property preparation, finance and property settlement, then later health and family phases. Read the coordinator for exact order and conditions.
- The world resolves once and supplies a modifier snapshot. Property settlement rechecks activation after finance because ownership can change.
- Pressure resolution handles recovery, signals, cast and mortality. Social resolution closes influence, resolves partner and family appraisal, then burnout. Terminal paths may bypass later phases.
- The simulator selects yearly events, manages a bounded follow-up queue and composes summaries. Event priority is encoded in ageUp().

## Registration and activation

[LifeSystems](../OneLife/LifeSystems.swift) contains SystemRegistry, YearlySimulationPhase, YearlyDomainRegistry and YearlyDomainPlugin. The built-in plan snapshots active systems. Explicit plugins run after their checkpoint in dependency order. IDs, missing or forward dependencies and cycles are validated. Inactive plugins are skipped, including dependencies. Each receives a fresh YearContext with the fixed yearly world snapshot.

The live registry includes personality and activity opportunities. Most domains still run as built-in coordinator phases. A plugin returns shared deltas and consequences through YearlyDomainOutcome for settlement. Its resolver should mutate only its owned state. Registration alone does not create persistence, actions or UI.

## Instant actions and choices

- LifeSimulator.execute(ActionRequest) routes registered, contextual and typed domain requests. Some specialized simulator methods also exist. Availability must match execution.
- InstantActionCoordinator.resolve in [PersistentSituations](../OneLife/PersistentSituations.swift) resolves registered actions against a candidate value and commits on completion. It invokes effects, cadence, social reactions, progression and domain handlers. Typed commands have separate paths.
- [DomainActionRegistry](../OneLife/DomainActionRegistry.swift) defines actions and activity routes. [DomainAction](../OneLife/DomainAction.swift) defines requirements, requests and outcomes. EventChoiceCoordinator.resolve applies choice effects; LifeSimulator.execute(choiceID) advances the queue and commits.
- [LifeEventRegistry](../OneLife/LifeEventRegistry.swift), [LifeContentPack](../OneLife/LifeContentPack.swift), [DomainEvents](../OneLife/DomainEvents.json) and [ConnectedStories](../OneLife/ConnectedStories.json) supply authored content. Connected records persist decisions and gate follow-ups.

## Persistence and replay

[LifePersistence](../OneLife/LifePersistence.swift) validates, migrates and atomically writes local saves. LifeState.currentSaveVersion is 72 in this working tree. Codable defaults and explicit migrations both matter. Simulator commits queue persistence; lifecycle saves have ordering protections. The run seed and separate advancing streams in [SeededRandom](../OneLife/SeededRandom.swift) support deterministic replay within a rules version. Avoid drawing randomness in previews.

## Presentation

[ContentView](../OneLife/ContentView.swift) hosts the shell. [LifeConsoleView](../OneLife/LifeConsoleView.swift), [EconomyViews](../OneLife/EconomyViews.swift), [SituationViews](../OneLife/SituationViews.swift), [VitalityBar](../OneLife/VitalityBar.swift) and [GamePresentation](../OneLife/GamePresentation.swift) render state and send requests. Presentation derives summaries and feedback from committed state. ContentView defaults to Life Dossier, with a classic dashboard fallback. Domain.primaryTabs in DomainAction defines the classic four-domain list. See [design philosophy](DESIGN_PHILOSOPHY.md) and [interactions](SYSTEM_INTERACTIONS.md).

The [previous architecture snapshot](Archive/Handoffs/Architecture-before-2027-01-01.md) retains earlier detail for historical reference.
