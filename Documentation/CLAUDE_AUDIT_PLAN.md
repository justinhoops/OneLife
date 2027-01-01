# Claude independent audit plan

These are assignments, not findings. Start with A1. Work one assignment at a time to conserve context. Read [CLAUDE.md](../CLAUDE.md), [architecture](Architecture.md), then the relevant targets below. Use the [finding format](ENGINEERING_WORKFLOW.md). Record the commit and working-tree status before reviewing. Do not scan the entire repository by default.

## A1 — Core architecture and state integrity

- **Read** [Architecture](Architecture.md), [decision log](DECISION_LOG.md), [Codex IX](CODEX.md).
- **Targets** [LifeSimulator](../OneLife/LifeSimulator.swift) ageUp, execute; [PersistentSituations](../OneLife/PersistentSituations.swift) YearlyTickCoordinator, InstantActionCoordinator, EventChoiceCoordinator; [LifeSystems](../OneLife/LifeSystems.swift) SystemRegistry, YearlyDomainRegistry; [LifeState](../OneLife/LifeState.swift).
- **Investigate** Where can mutations occur before rejection? Are phase activation and settlement ordered consistently? Can a read-only path advance RNG? Are plugin ownership and dependency contracts enforced or only conventional?
- **Deliver** A state mutation and phase map plus evidence-ranked findings with exact paths.
- **Accept** Trace one instant, one yearly and one choice path; identify verified boundaries and provide reproduction or a specific missing test for each concern.
- **Scope** Read-only. Follow only necessary callees. No redesign or gameplay changes.

## A2 — Cross-domain interconnectedness

- **Read** [System interactions](SYSTEM_INTERACTIONS.md), [technical debt](TECHNICAL_DEBT.md), [feature audit](Working/FEATURE_INTEGRATION_AUDIT.md).
- **Targets** [EssentialLifeDomains](../OneLife/EssentialLifeDomains.swift) LifeThreadSystem, CareerSystem, FamilySystem; [EconomyPolicy](../OneLife/EconomyPolicy.swift) FinanceSystem; [AssetState](../OneLife/AssetState.swift) AssetSystem; [PersistentSituations](../OneLife/PersistentSituations.swift) resolveCore; [ReactionSystem](../OneLife/ReactionSystem.swift) ReactionResolver.
- **Investigate** Do work, debt, illness and care pressures reach their intended receivers? Where is logic duplicated? Which consequences persist or stabilize?
- **Deliver** Sender-to-receiver traces and gaps with concrete player consequences.
- **Accept** Trace at least three distinct handoffs, including settlement and recovery, and separate intended behavior from demonstrated gaps.
- **Scope** No new domain proposals or broad cleanup. Inspect politics or geography only when a traced dependency requires it.

## A3 — Simulation balancing

- **Read** [Design philosophy](DESIGN_PHILOSOPHY.md), [activity cadence](Working/ACTIVITY_CADENCE_IMPLEMENTATION.md), [economy](ECONOMY.md).
- **Targets** [LifeSystems](../OneLife/LifeSystems.swift) AdaptiveActivityCadence, ActionCadenceSystem; [EconomyPolicy](../OneLife/EconomyPolicy.swift) EconomyCalculator; [EssentialLifeDomains](../OneLife/EssentialLifeDomains.swift) ActivityOpportunitySystem, CareerSystem; [SeededLifePlaytest](../Scripts/SeededLifePlaytest.swift).
- **Investigate** Can repeated or overlapping actions bypass limits? Are costs and risks retained? Do progression and opportunity requirements support viable alternatives?
- **Deliver** Reproducible candidate exploits or bounded balance concerns with seeds, action sequences and measured outcomes.
- **Accept** Separate intended rewards from repeat abuse; label unmeasured hypotheses. Compare ordinary and repeat-maximizing behavior where evidence exists.
- **Scope** No tuning or production changes. Use existing probes only with authorization to run them.

## A4 — Persistence

- **Read** [Architecture](Architecture.md), [save replay](Working/PHASE_6_SAVE_REPLAY.md), [testing](TESTING.md).
- **Targets** [LifePersistence](../OneLife/LifePersistence.swift) load, save, migration; [LifeState](../OneLife/LifeState.swift) Codable implementation and currentSaveVersion; [WorldState](../OneLife/WorldState.swift) decoding; [SeededRandom](../OneLife/SeededRandom.swift).
- **Investigate** Are defaults and migrations safe for missing fields, pending choices, RNG and partially used actions? Can old queued writes supersede lifecycle saves?
- **Deliver** Version and restoration risk matrix with fixture recommendations.
- **Accept** Trace one legacy migration and one current round trip; specify exact fields, expected behavior and evidence gaps.
- **Scope** No schema edits or modification of real user saves. Use temporary fixtures if execution is authorized.

## A5 — Architectural scalability

- **Read** [Architecture](Architecture.md), [roadmap](ROADMAP.md), [decision log](DECISION_LOG.md), [G2](Archive/Implemented-2027-01-01/GEOGRAPHY_G2.md).
- **Targets** [LifeSystems](../OneLife/LifeSystems.swift) YearlyDomainRegistry, SystemRegistry; [PoliticsCareerSystem](../OneLife/PoliticsCareerSystem.swift) PoliticsSystem; [GeographyCatalog](../OneLife/GeographyCatalog.swift); [WorldState](../OneLife/WorldState.swift); [EssentialLifeDomains](../OneLife/EssentialLifeDomains.swift) CareerState, FamilyState.
- **Investigate** What integration is needed for a new career, city or household feature? Which activation, persistence and action surfaces must change? Where does the Rule of Two strain?
- **Deliver** A minimal extension checklist and prioritized risks tied to current seams.
- **Accept** Ground each proposed seam in source and distinguish existing support from future design.
- **Scope** Design review only. Avoid speculative frameworks and new product scope.

## A6 — Testing and regression risks

- **Read** [Testing](TESTING.md), [validation](HANDOFF_VALIDATION.md), [feature audit](Working/FEATURE_INTEGRATION_AUDIT.md).
- **Targets** [Unit tests](../OneLifeTests), [UI tests](../OneLifeUITests), [CoreRuntimeProbe](../Scripts/CoreRuntimeProbe.swift), [FeatureIntegrationAudit](../Scripts/FeatureIntegrationAudit.swift), [save replay gate](../Scripts/ReleasePlaytestGate.swift).
- **Investigate** Which invariants lack route-level tests? Which recorded failures remain unverified? Do probes exercise real UI requests and save restoration?
- **Deliver** Prioritized coverage matrix with commands, fixture needs and known evidence limitations.
- **Accept** Distinguish compile, runtime, historical and current evidence. Include deterministic replay, migrations, accessibility and rejection paths.
- **Scope** Read-only coverage analysis. Do not repair tests or claim a pass without a run.
