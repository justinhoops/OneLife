# Phase 3 — Life orchestrator

## Implemented

`LifeSimulator.ageUp` checks whether aging is permitted, invokes the yearly coordinator, then presents the resolved outcome and saves. Simulation work now lives in three explicit stages of `YearlyTickCoordinator`.

| Stage | Responsibilities |
|---|---|
| `resolveCore` | Advance age, mature reactions, resolve world and education, career and enterprise, finance and property, legal and prison, health, family, threads and personality. |
| `resolvePressure` | Open recovery windows, derive life signals, resolve active cast and evaluate mortality. |
| `resolveSocial` | Close influence, resolve partner and family responses, absorb momentum and resolve burnout for surviving lives. |

The coordinator retains explicit ordering where a later domain consumes an earlier result. Typed results carry the information needed by presentation and subsequent stages. Terminal outcomes stop the later stages.

## Registration and activation

`YearlySimulationPhase` lists the phases in dependency order and maps state-contingent phases to `SimulationSystemID`. `SystemRegistry.yearlyPlan` captures the active systems after the age increment. Property settlement rechecks asset activity after finance because ownership can change during the tick.

Core phases remain active. Career-related enterprise processing shares the career activation gate. Cast and partner processing retain separate gates.

The built-in phase plan describes activation and ordering. The subsequent registered-domain extension executes explicitly registered adapters at these checkpoints. Personality is the first production adapter. See Codex VIII in [the design codex](../../CODEX.md#codex-viii-registered-domain-execution). Adding a new checkpoint still requires coordinator wiring.

## Domain handoffs

Finance owns property cash settlement and temporary housing updates. Health and relationships receive venture effects. Family and relationships receive prison bond effects. Domain-specific calculations remain in their owning systems.

## Verification

- Feature audit passed 18 of 18 checks.
- New tests passed for phase dependencies, property activation rechecking and deterministic core replay.
- The iOS unit suite ran 435 tests and reported the same eight previously observed issues.
- The source inventory was regenerated and checked.
- The host Release probe completed 2,300 action samples and 50 yearly samples. Action p95 was 0.208 ms and yearly p95 was 0.322 ms. Physical-device performance remains unmeasured.

The refactor preserves the existing yearly order and event priorities. Full UI journey coverage and the eight baseline issues remain open.
