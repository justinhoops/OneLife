# OneLife Manifesto

## Codex I: The Architectural Manifesto
### The Orchestrator & Domain Pattern

The game engine follows a strict Separation of Domains. The codebase is a collection of specialized systems.

- **Rule of Two** — If a class or system manages logic across more than two domains, decouple it.
- **GameState** — Holds domain states, manages the yearly tick and persistence. Domain systems calculate logic.
- **Domain Sovereignty** — States are pure data containers. Systems transform state based on inputs and own their domain logic.
- **Efficiency and Scalability** — New domains plug into the orchestrator without breaking existing systems.

## Codex II: The Design Philosophy
### Raw Authenticity vs. Playable Simulation

- **Uncomfortable Realism** — Simulate life with honesty and grit without making play a tedious chore.
- **Anti-Exploit** — Wealth is earned. Success requires an alignment of traits, progression and luck.
- **Meaningful Depth** — Complexity is proportional to impact. Refactor chores and give bland features domain-specific consequences.
- **Continuity** — Ask whether each mechanic feels like the same game. Maintain consistent UI language and interaction density.
- **App Store Balance** — Use an accessible level of abstraction while preserving honesty.

## Codex III: Optimization & System Logic
### Domain Sovereignty & Hibernation

- **State-Contingent Execution** — Run domains when active or influential. Skip inactive systems during the tick.
- **Modifier Pattern** — Retrieve environmental variables such as taxes and cost of living from policy modifiers.
- **Lazy NPC Resolution** — Resolve nonessential NPC aging or decay on interaction where appropriate.

## Codex IV: The UI/UX Manifesto
### The Trinity of Interface

- **Glance Rule** — Players can identify their top three statuses within two seconds. Use icons and short impact lines.
- **Color as Data** — Red signals danger or deficit. Green signals growth or surplus.
- **Thumb Zone** — Place primary actions at the bottom center, navigation above, and infrequent settings at the top.
- **Progressive Disclosure** — Show aggregate status, then specific buckets, then granular actions or results in contextual modals.

## Codex V: The Unified Signal & Event Architecture

The orchestrator uses state observation to reflect simulation state in the UI. Logic systems do not push UI updates.

- **Micro** — Low-latency haptic click for taps.
- **Minor** — Subtle icon color flash for small changes.
- **Major** — Distinct haptic and modal for domain shifts.
- **Critical** — Heavy haptic and full-screen overlay for life-altering events.

## Codex VI: Narrative & Prose Management
### The Narrative Compression Engine

Use a headline-first structure. Headlines contain five to seven words. Show direct impact bullets and at most three choices. Flavor text shifts with character state, including depression and burnout.

## Codex VII: The Summary-to-Action Pipeline

1. **Vitality Bar** — Persistent net worth, health and age.
2. **Domain Overview** — Net velocity and pressures, using color as data.
3. **Deep Ledger** — Player-initiated contextual modal for individual buckets.

Keep Age Up within bottom-center thumb reach. Preserve continuity with the main screen and aim to avoid unnecessary scrolling.

## Codex VIII: Narrative Compression Engine

Keep prose concise and state-sensitive. Lead with a five-to-seven-word headline, show domain consequences as direct bullets, and offer at most three distinct options.

## Codex IX: Registered Domain Execution

The yearly orchestrator owns phase order and shared settlement. Domain adapters own their state transitions.

- Register each adapter in `YearlyDomainRegistry.registeredPlugins` with a stable ID, owner, checkpoint, activation predicate and dependency IDs.
- Checkpoints run after their built-in work. Dependencies order adapters within or across earlier checkpoints. Inactive dependencies are skipped, so activation must check state prerequisites.
- Return shared stat changes and cross-domain consequences through `YearlyDomainOutcome` for one-time settlement. Mutate only the adapter's own state directly.
- Duplicate or empty IDs, missing dependencies, forward dependencies and cycles are invalid. Registration is validated at startup.
- The world modifier snapshot is fixed for the year. Each adapter receives a fresh `YearContext`.
- Registration enables yearly execution. Persistent state, migrations, player actions and UI require their own integration.
- Test activation, ordering, consequences, deterministic replay and visible feedback.

See [the design codex](Documentation/CODEX.md) for the broader design contract.

## Codex X: Performance Evidence

Measure yearly work under Points of Interest intervals. Preserve seeded behavior when caching immutable indexes. Run `bash Scripts/run_performance_gate.sh` after hot-path changes. Compare repeated Release host runs against the recorded baseline. Physical-device Release traces remain the authority for UI responsiveness and release performance.

## Codex XI: Authored Story Arcs

Build original storylets around real domain pressures. Persist choices and use contextual follow-ups with a cooldown. Keep domain mutations with their owners. Test every branch and save round trip, then review the player-facing experience in a full life.

## Codex XII: Natural Playtest Evidence

Validate authored content through ordinary seeded lives as well as constructed fixtures. Track eligibility, exposure, follow-ups, blocked choices and repetition. Give rare eligible openings a bounded path into the yearly queue. Preserve higher-priority recovery and milestone events. Use `bash Scripts/run_seeded_playtest.sh` for repeatable cohort evidence. Human timing and accessibility checks remain separate release gates.

## Codex XIII: Authored Domain Packs

Prefer reusable content packs for events using existing mechanics. Declare eligibility, repeat spacing, and up to three meaningful choices. Route bounded adjustments through domain owners. Keep personality-event limits separate from ordinary domain content. Validate resource loading, selection, save round trips and natural cohort exposure.

## Codex XIV: Connected Stories

Author multi-year stories in `OneLife/ConnectedStories.json` with stable IDs, relevant opening requirements, a bounded delay and a continuity rule. Supply follow-up text for each opening choice. Persist decisions and relevant context, resolve each chapter once, and route consequences through domain owners. Preserve higher-priority yearly events and keep openings spaced. Test every branch, save compatibility and natural exposure. See [Phase 7 connected stories](Documentation/Working/PHASE_7_CONNECTED_STORIES.md).

## Engineering handoff

- Start with [current state](Documentation/CURRENT_STATE.md) and [architecture](Documentation/Architecture.md). Use [system interactions](Documentation/SYSTEM_INTERACTIONS.md) for domain handoffs.
- Follow [engineering workflow](Documentation/ENGINEERING_WORKFLOW.md) for evidence-based findings and approved implementation phases.
- Claude entry point is [CLAUDE.md](CLAUDE.md). Independent assignments are in [the audit plan](Documentation/CLAUDE_AUDIT_PLAN.md).
- Preserve unrelated working-tree changes. Verify source and current test evidence before treating historical notes as current.
