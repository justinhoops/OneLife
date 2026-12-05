# Instant actions domain inventory

**Status:** Core complete; Founder E1 v1 implemented, validation open
**Date:** October 19, 2026

## Dynamic actions — Slice 1 complete (October 18, 2026)

Dynamic pressure actions remain in the existing two-column domain grid and require the corresponding pressure to be Medium or High. Cash exposes workload pressure from `max(career.workload, career.burnout)` at 45/65. The first pressure set is Protect Sleep Tonight, Delegate One Thing, Take a Sick Day, Negotiate One Payment, Manage the Flare, Fight Back With Care, and Push Through Faster. Sick Day additionally requires employment and paid leave; the other actions retain their health, debt/shortfall, workload, and condition gates.

Focused person-specific actions are supplied by the existing Suggested row: partner actions Plan the Low-Pressure Night and Ask Them to Take One Thing Off Your Plate; cast NPC action Address the Jealousy Directly; family action Ask Family for Quiet Help; and adult-child actions Call Without Advice and Send Money Quietly. Child targets use the existing child ID and outcome/bond/dependency data.

All 13 actions resolve through the ordinary instant coordinator and simulator outcome/ledger recording path. Pressure visibility is deterministic and hibernates below threshold. Focused requests validate the current target and eligibility at execution. Recovery choices are independent action choices; no persistent resilience mode or save migration was added.

## Crime/Risk — Slice 2 complete (October 19, 2026)

The existing Crime console now includes five distinct operations: Mischief, Pickpocket, Porch Piracy, Money Laundering, and Bribing an Official. The first three are solo starter operations from age 14; the financial operations are available from age 18. Existing operations retain their organization-rank gates. No duplicate robbery alias or main Life-grid crime action was added.

Each operation has its own risk, payout, heat profile, failure cost, legal severity, and short outcome flavor. Results use stable `crime.operation.*` action keys in history and playtest moments. Financial-crime costs and effects flow through Finance and Legal; operation heat, notoriety, reputation, detection, and family reactions remain in the existing Crime and reaction systems.

Family discovery is an independent seeded legal-stream roll when police do not record a case. It uses the configured risk/heat/notoriety/bond formula, skips when there are no family contacts, and produces no more than one family reaction per operation. A recorded case continues to trigger the existing family consequence without an extra discovery roll.

All player actions must flow through the existing registry and simulator/reaction boundary. New actions require a title, requirement, preview copy, effect/result, narrative flavor, and deterministic seeded behavior.

## Assets / Property — Slice 3 complete (October 19, 2026)

Property management adds contextual actions to each owned property's existing manager: Pay Down Mortgage, Inspect Tenant, Host a House Event, and Flaunt Wealth. Availability is derived from live property and cash state; missing or sold property targets cannot execute. Mortgage payments go directly to principal and recalculate the scheduled payment. Tenant inspection reports the current tenant's reliability/care and property condition without changing the lease. All four actions are limited to once per property per year; inspection and annual-use markers are gameplay-neutral.

Existing rent, repairs, amenities, and sale controls remain the canonical paths. Results receive stable `asset.*` history keys and use the existing asset-transaction playtest recording path; no FameProfile or `knownFor` system was added.

Focused property/economy coverage passes (38 tests). The Assets UI journey currently fails while locating its existing `Manage Property` control before opening the property manager; standard and accessibility-size visual verification is still open.

## Health — Slice 4 implemented (October 19, 2026)

Health now includes Build a Healthy Routine and Train Hard as ordinary actions, plus pressure-gated Skip Sleep for Work and Take a Mental Health Day, and the adult-only Binge Drink choice. Existing Preventive Care, Therapy / Support, Manage Condition, Cut Back, and Slice 1 pressure recovery actions remain the established routes for care, chronic management, and sleep protection.

New effects are owned by `ConditionHealthSystem` and update physical/mental wellbeing, body load, addiction pressure, or illness-thread stability. Workload and age gates read existing state. No habit profile, diet tracker, persistent resilience mode, or save migration was added. All actions use the ordinary instant coordinator and simulator outcome/ledger path.

The generic iOS Simulator build passes. Automated action tests and manual grid/accessibility review remain open.

## Occupation and special careers

- Athlete: mature reference path where present in the active implementation.
- Founder E1: `closeMajorDeal`, `aggressiveExpansion`, `keyHire`, `cultureReset`, `mediaSpotlight`, and `pivotBusiness` are the planned first slice.
- Consumer electronics adds registry-backed product-development actions for phones, computers, tablets, consoles, wearables, VR/AR, and audio after company entry.

Founder actions must expose meaningful trade-offs across execution, team health, mental load, cash, momentum, and family consequences. They must not mutate state from the view.

## Existing primary domains

- School
- Cash
- Love
- Play
- Health as a cross-cutting action surface

## Core registry acceptance

- [x] Every `ActionID` has exactly one registry entry.
- [x] Every core action has requirements, preview metadata, effects, immediate narrative, and a micro-beat.
- [x] Every core action executes in a valid state fixture and returns an immediate `ActionOutcome`.
- [x] Fixed seed + fixed state + fixed action produces the same state and outcome.
- [x] ID/domain lookup is pre-indexed; views do not scan or calculate action effects.
- [x] Mutually exclusive stage/school actions hibernate off the visible UI surface.
- [x] Persistence runs outside the tap-to-result path and lifecycle flushes preserve newest-state ordering.

## Founder E1 acceptance checklist

- [x] Six Founder actions are registry-backed and requirement-gated; recovery and exit are registered too.
- [x] Uncertain Founder outcomes use the seeded career random stream.
- [x] Founder actions use the standard instant reaction coordinator.
- [x] Work UI reads FounderState and routes choices through the simulator.
- [ ] Momentum tuning and dashboard/Debug console parity verification remain open.
