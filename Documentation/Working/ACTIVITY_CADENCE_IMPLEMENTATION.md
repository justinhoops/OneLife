# Activity cadence and progression — implementation plan

Date: 2026-12-30
Status: Phases B and C implemented as narrowly scoped pilots; see [adaptive cadence](../Archive/Implemented-2027-01-01/ACTIVITIES_PHASE_2_CADENCE.md) and [durable practice](../Archive/Implemented-2027-01-01/ACTIVITIES_PHASE_3_SKILL.md). Phases D–F remain planned.
Parent: [Activities expansion](ACTIVITIES_EXPANSION_PLAN.md)

## Decision

Use a hybrid of finite, state-dependent annual practice windows, diminishing
reward potential, and shared reward ceilings. Do not make every activity use the
same 1–5 tap allowance. Competence improves useful results and sometimes the
number of worthwhile practice sessions, but does not provide unlimited rewards.
No global energy meter or mandatory action budget. Keep costs, risks and genuine
consequences even when positive practice benefits are exhausted.

## 1. Authored policy profiles

Start with four profiles. Numbers below are initial balance hypotheses, not a
public contract, and apply only to opted-in activities.

| Profile | Annual opportunity | Reward |
|---|---|---|
| Experience | 1 meaningful benefit per action; a distinct event can still be consumed within a shared bucket | Small immediate mood/enjoyment/connection effects; no persistent skill by default |
| Practice | 1–4 worthwhile sessions from owner-provided readiness, optionally allow a fifth only for a specifically justified activity | Skill gain with variation and diminishing returns, modest wellbeing; higher competence improves quality/reliability rather than all gains |
| Project | Start/progress/release using its existing owner, elapsed years and committed resources | Persistent portfolio or outcome; no instant repeat-completion |
| High stakes | Bounded real attempts, owner-specific requirements and risk | Experience/proficiency, potential income and genuine adverse consequences; avoid generic payout multipliers |

Example practice weights: first 100%, second 60–85%, third 25–55%, fourth
0–30%. A fifth, if any, must be explicitly authored. Sample only inside the
bounded envelope; once exhausted an exceptional roll cannot bypass caps.
No guarantee that an experienced player gains more raw skill than a beginner:
mastery has slower gains near the ceiling even as execution improves. Costs and
risk do not use positive reward discounts.

## 2. Stable annual readiness and uncertainty

Resolve capacity using a small pure owner-provided readiness snapshot (skill,
relevant talent or habit, wellbeing and pressures) plus a bounded seeded
variation, once per activity family and age, on the first committed use if an
outcome requires it. Persist that window for the age; do not reroll because the
player changes screens, previews an action, reloads, or improves a stat midyear.
Current injury, recovery, incarceration, affordability, pending event and
other authoritative restrictions still apply on every attempt. New capacity is
resolved next age. Immediate health deterioration may restrict access; it
never creates extra capacity by toggling the restriction.

Use existing SeededRandom streams for committed outcomes. Read-only previews
and availability must not advance RNG. Use a deterministic, read-only estimate
before the first commitment; do not display a guaranteed capacity or predicted
roll. Draw and persist on the candidate state only on a committed action, not
on explicit rejection. Avoid hidden moving goalposts: disclose when benefits
are exhausted and why an activity is unavailable.

UI: use 'Fresh', 'Productive', 'Slowing down' or 'Enough for this year' where
useful, and succinct outcome feedback; never expose a fixed stat-per-tap recipe
or a universal attempt countdown. Keep exact price, important risks, locked
reasons and current stat values transparent. Player may choose to stop;
never require exhausting the window for viability.

## 3. Anti-farming across categories

Add an age-keyed, bounded shared reward ledger for opted-in repeatable rewards.
Use stable IDs keyed by outcome family rather than UI category (fitness,
recreation/mood, learning, relevant domain skill, extra-work income).
An action can have several reward components; author which bucket each positive
component uses. Store actual accepted positive reward, not nominal attempted
gain, and never replenish the bucket when a negative effect occurs. Cap before
settlement, record atomically, and suppress only the explicitly tagged
repeatable reward component. Do not truncate all net state changes: independent
event rewards, social reactions, health recovery, legal consequences and costs
have different contracts. Treat shared positive benefit from gym/run/swim as
one bounded source even when accessed from Health rather than Activities.

For initial pilots tune ceilings against yearly drift and existing ranges.
Skill-specific budgets can distinguish truly different skills, while generic
stat gains share a common bucket. Cap repeated influence/decision-signal,
personality or relationship rewards if a pilot can farm them through domain
effects. Do not rewrite unrelated events, treatment, career advancement, or
ordinary annual income. For risky actions, owner-level limits/settlement govern
profits and experience, not a shared generic cash clamp.

Persist sparse used records only, bounded by authored buckets/active age.
Do not persist one record per future button or create a yearly scan of inactive
features. On migration, preserve existing actionUseRecords; conservatively
account for already-used opted-in actions or defer new reward windows until
next age for ambiguous legacy in-progress years. Never create a second grant
for a saved partially played year. Verify round-trip and migration behavior.

## 4. Integration with code

- DomainAction.swift / DomainActionRegistry.swift: optional presentation-neutral
  reward/cadence profile metadata or a pure policy registry, stable activity
  family/bucket IDs. Keep existing ActionCategory ownership intact.
- LifeSystems.swift / ActionCadenceSystem: preserve legacy policy API and behavior
  for non-opted-in actions. Derive window and reward allowance from inputs;
  avoid cross-domain state mutation.
- LifeState.swift: extend existing age-based action usage with sparse reward
  records, not a new duplicate action-use counter. Codable compatibility and
  migration through LifePersistence.swift.
- PersistentSituations.swift / InstantActionCoordinator: apply cadence inside
  the existing candidate transaction; pass accepted bounded reward allowances
  into owners before effects are applied. Record commitment, costs, RNG and
  ledger together. Generic effects, social effects and owner-owned progression
  currently have separate paths; do not assume scaling EffectRange covers all
  of them. Scope first pilot to explicitly tagged and tested sources.
- LifeSimulator.swift: availability consumes the same policy semantics as
  execution. Keep recovery exceptions owner-defined and typed command routes
  canonical. Audit typed commands separately before applying cadence to them.
- Activity screen: read-only status and context, existing result pipeline.
  No domain logic in SwiftUI.
- Owner systems: durable proficiency, project histories, consequences and
  optional career opportunity conditions. Owner-supplied readiness is a small
  input value rather than the cadence system inspecting every domain.

## 5. Implementation sequence

A. Category hub (original Phase 1): route-only integration with no rebalance.
   Validate that canonical and Activities entry share action IDs and usage.
B. Cadence pilot (early Phase 2): add opt-in profiles and bounded ledger;
   pilot exercise and recreation (plus a second equivalent fitness or leisure
   action). Keep existing careers and recovery behavior untouched. Verify
   shared caps, varying capacity and deterministic outcomes before expanding.
C. Durable practice pilot: use an existing relevant owner-supported skill
   (school athlete practice, subject to its requirements); introduce hobby
   music/adult athletics only when its owner supports part-time progression.
   Verify skill persists without occupation changes and mastery does not
   translate into disproportionate generic stat gains.
D. Consequential activities ([implemented](../Archive/Implemented-2027-01-01/ACTIVITIES_PHASE_4_CONSEQUENCES.md)): integrate crime and side income through existing
   specific limits/risk/costs. Keep genuine failed actions committed; no
   unlimited retries. Audit each typed command instead of bulk-converting.
E. Opportunities ([implemented](../Archive/Implemented-2027-01-01/ACTIVITIES_PHASE_5_OPPORTUNITIES.md)): a bounded yearly discovery check after eligibility, persisted
   offer/expiry/cooldown, accept/decline without auto-replacing the current
   career. No repeated tap rerolls or hidden eligibility promises.
F. Content scale-out ([implemented](../Archive/Implemented-2027-01-01/ACTIVITIES_PHASE_6_CONTENT.md)): 30 new optional actions in eight categories, three new category pages, and shared canonical reward windows.

## Verification and release gate

- Unit tests: first/last eligible attempt, capacity variation over seeded fixtures,
  bounded reward envelopes, high vs low competence, near-mastery, health and
  financial restrictions, next-age reset, independent buckets, no refill after
  loss, overlapping actions and routes, zero extra reward after ceiling,
  invalid requests/rejection preserving state and RNG.
- Test registered and typed routes separately, plus canonical interface parity,
  rapid double tap, preview idempotence, save/reload midyear, old saves and
  deterministic replay. Confirm normal career and emergency recovery behavior
  remain unchanged.
- Seeded cohort/balance harness: compare ordinary, repeat-maximizing,
  category-switching and risky policies. Report actual per-age gains, distribution
  of practice windows, net costs, adverse outcomes, and time to meaningful
  hobby milestones. Reject designs where exhaustive clicking becomes dominant
  or progression requires exhausting every repeat. Review variance against
  existing playtest policies and tune per pack rather than forcing a single
  numerical rule.
- Run feature audit, seeded playtest and performance gate after hot-path changes.
  Preserve seeded behavior within a given rules version; intended gameplay
  balance changes can alter old replay trajectories, so document them and do
  not claim cross-version bit-for-bit replay.
- Human verification: outcomes feel varied yet understandable; no excessive
  taps; clear exhaustion messaging; VoiceOver, Dynamic Type, Reduce Motion.
