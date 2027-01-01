# System interactions

This map describes implementation seams. It does not certify every reachable branch. Trace the sender, settlement and receiver when changing a consequence.

| Source → receiver | Current mechanism | Navigation |
| --- | --- | --- |
| World → finance, career, assets, health | Yearly modifier snapshot supplies policy and market context | [WorldState](../OneLife/WorldState.swift) WorldSystem.modifiers, [EconomyPolicy](../OneLife/EconomyPolicy.swift) EconomyCalculator |
| Geography → school, household budgets | Seeded birthplace informs school environment; residence feeds local wages, essentials, rent and state tax | [GeographyCatalog](../OneLife/GeographyCatalog.swift), [LifeSystems](../OneLife/LifeSystems.swift) EducationSystem, [G2](Archive/Implemented-2027-01-01/GEOGRAPHY_G2.md) |
| Education → career, finance | Graduation and postsecondary choices apply transition outcomes | [LifeSystems](../OneLife/LifeSystems.swift) EducationSystem, [PersistentSituations](../OneLife/PersistentSituations.swift) resolveCore |
| Career → health, relationships | Workload, burnout and enterprise impacts feed pressure and partner response | [EssentialLifeDomains](../OneLife/EssentialLifeDomains.swift) CareerSystem, [LifeSystems](../OneLife/LifeSystems.swift) BurnoutSystem |
| Finance ↔ assets | Property prepares income and obligations, finance settles cash and mortgages, assets finalizes receipts | [AssetState](../OneLife/AssetState.swift) AssetSystem, [EconomyPolicy](../OneLife/EconomyPolicy.swift) FinanceSystem.transact |
| Debt, illness, care, legal trouble → other domains | Typed DomainConsequence and LifeThread carry bounded pressure and stabilization | [EssentialLifeDomains](../OneLife/EssentialLifeDomains.swift) LifeThreadSystem, [LifeSystems](../OneLife/LifeSystems.swift) YearContext |
| Family ↔ health, finance | Care load and appraisal affect capacity and financial decisions; family owns its state | [EssentialLifeDomains](../OneLife/EssentialLifeDomains.swift) FamilySystem, [PersistentSituations](../OneLife/PersistentSituations.swift) FamilyAppraisalSystem |
| Decisions → NPCs and partner | Typed signals and reaction resolution interpret actions against person state | [ReactionSystem](../OneLife/ReactionSystem.swift), [PartnerReactivitySystem](../OneLife/PartnerReactivitySystem.swift), [PersistentSituations](../OneLife/PersistentSituations.swift) DynamicCastSystem |
| Crime → legal, prison, career, relationships | Operations produce legal exposure and potential cases; prison and reaction systems resolve their own outcomes | [CriminalLegalPipeline](../OneLife/CriminalLegalPipeline.swift), [CriminalPathState](../OneLife/CriminalPathState.swift), [PrisonState](../OneLife/PrisonState.swift) |
| Politics → career, finance, events | Career action effects enter office progression; annual politics resolution and events run through career and simulator | [PoliticsCareerSystem](../OneLife/PoliticsCareerSystem.swift) PoliticsSystem, [LifeSimulator](../OneLife/LifeSimulator.swift) ageUp |
| Activity practice → opportunities | Cadence limits and durable practice feed discovery; offers require separate acceptance | [LifeSystems](../OneLife/LifeSystems.swift) AdaptiveActivityCadence, [EssentialLifeDomains](../OneLife/EssentialLifeDomains.swift) ActivityOpportunitySystem |
| Events → domains and later events | Choice effects settle through the choice coordinator; connected stories persist decisions and context | [PersistentSituations](../OneLife/PersistentSituations.swift) EventChoiceCoordinator, [LifeContentPack](../OneLife/LifeContentPack.swift) ConnectedStorySystem |

## Boundaries to verify

- Cross-domain pressure is a design contract. Check direct shared-stat settlement and specialized commands as well as typed consequences.
- A residence setter exists, but a complete player moving flow is not established by the setter. Local elections and commute modeling remain follow-up work in [G2](Archive/Implemented-2027-01-01/GEOGRAPHY_G2.md).
- Registration, UI reachability, save restoration and actual outcomes are separate integration checks. See the historical [feature integration audit](Working/FEATURE_INTEGRATION_AUDIT.md).
