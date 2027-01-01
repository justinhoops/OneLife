# Activities expansion — proposed working plan

Date: 2026-12-30
Status: Discovery, adaptive cadence, and durable school-athlete practice pilots implemented. Broader activity content packs remain planned. The updated sequence in [Activity cadence and progression](ACTIVITY_CADENCE_IMPLEMENTATION.md) supersedes the original numbered content roadmap below.

## Direction

Make Activities the sandbox discovery surface: players can choose how to spend time,
explore opportunities and pursue experiences outside their main occupation.
Keep the existing original Life Dossier presentation and use category-first navigation,
not a visually copied interface. Career, People, Money and Health retain their canonical
detail screens. Activities routes into their actions as appropriate.

### Career backlog (earmarked, not cancelled)

1. Normal occupation differentiation: connect authored occupation salaries and pressures
   to actual progression, credentials and profession-specific choices.
2. Professional athletics: school to college, professional competition, decline/retirement.
3. Diamond sectors: distinct industry operations beyond shared founder management.
4. Performance/fame: full musician, actor and creator career loops.
5. Additional occupations and special careers: military, medicine, law, corporate leadership.

Prefer activities that produce credible experience, relationships and interests that
later career slices can consume. Never present an unimplemented career as available.

## Proposed activity taxonomy

| Category | Initial content / existing routes | Expansion candidates (not implemented by this plan) |
|---|---|---|
| Leisure | Hobby, quiet night, recreation | Reading, gaming, cinema, dining, concerts |
| Social life | See friends, party, family dinner, date routes | Host gathering, nightlife, clubs, meet new people |
| Crime & trouble | Existing solo crime and criminal/legal detail routes | Age-appropriate mischief, richer consequences, lawful exit/recovery |
| Fitness & wellness | Exercise, rest, healthy routine, care routes | Gym, running, recreational sports, meditation |
| Creative pursuits | Existing supported creative-project routes | Writing, instruments, painting, photography, hobby-level music |
| Learning & skills | Skill course, certification, school/college routes | Languages, self-study, extracurricular training |
| Side income | Existing side hustle and extra-work routes | Freelancing, selling crafts, small gigs, ventures |
| Travel & outings | Existing leisure actions where relevant | Day trips, vacation, relocation scouting; require economy/world integration |
| Community | School service activity where eligible | Volunteering, community groups, charity, civic participation |
| Lifestyle & personal care | Existing health/recovery and asset routes where relevant | Grooming, style, shopping; purchases use finance/asset owners |
| Pets & companions | No existing pet domain confirmed | Adoption, care, recurring expense, bonding, aging/loss; deferred lifecycle slice |

Initial home should show only populated, relevant categories. Do not create empty
category destinations; make new categories visible when a working first slice ships.
Keep prison restrictions and other context gates authoritative.

## Navigation and ownership

- Activities home: current fun/happiness overview, at most three relevant suggestions,
  then a scan-friendly set of category rows with clear symbols and short labels.
- Category destination: focused action list or existing specialized detail route.
  Person selection belongs in relevant social contexts, not on the category home.
- Actions: existing instant feedback, optional preview, readable unmet requirements;
  confirmation only for consequential irreversible or costly choices.
- Age-up remains separate and in thumb reach. Respect native accessibility, dynamic
  type, Reduce Motion, safe areas and existing Dossier design.
- Activity category is presentation metadata, independent of ActionCategory,
  which is currently used for domain ownership/burnout classification.
- Build a small typed route catalog: references registered ActionID, contextual
  action + target picker, typed DomainCommandRequest or canonical detail sheet.
  Reuse LifeSimulator availability/execute. Do not clone actions, costs, cooldowns,
  random rolls or state for additional entry points.
- Registered and typed routes must enforce the same availability as their canonical
  screen. Validate the typed-command paths during migration, including rejected
  commands, recovery restrictions and pending events. Do not treat a returned
  outcome alone as proof of success.
- Activity content uses owner-owned requirements, repeat limits and effects.
  Add durable state only when a meaningful ongoing mechanic needs it, e.g.
  hobby proficiency or pet care. New active yearly adapters use the registered
  domain execution contract; inactive systems hibernate.
- Track distinct decisions and bounded repeat use rather than unlimited stat/cash
  farming. A category is successful only if actions differ in meaningful consequence.

## Activity progression and reward rules (design direction)

See [Activity cadence and progression implementation plan](ACTIVITY_CADENCE_IMPLEMENTATION.md) for the detailed hybrid cadence, reward-ledger, integration and test contract. The category-first routing phase remains balance-neutral.

Activities share the instant-action transaction, requirements, seeded randomness,
feedback, domain effects and persistence machinery. They are not a second yearly
engine. The player may pursue several interests alongside a normal job, school
or another career. Do not set CareerClass, replace the occupation, or force the
player into a special career when they begin recreational or side activities.

Separate three types of reward:
- Immediate wellbeing: fun, mood, connection or modest existing stat changes.
  Do not create permanent progression from every button. Allow ordinary yearly
  drift to reflect changing circumstances.
- Lived experience: persist only meaningful skill, participation, portfolio,
  relationships or achievements in the relevant existing owner. Where no owner
  yet supports hobby-level experience, add that small owner-owned state as part
  of a later vertical slice, not a generic global skill tree.
- Consequences: costs, recovery, injury, social obligations, criminal records,
  or financial losses remain real and are handled by their authoritative domains.
  A risky failed action may have a lasting result even when it awards no benefit.

OneLife already has ActionCadenceSystem and persisted ActionUseRecord: most
registered actions are once per age, selected routines up to three and income
actions up to two, with diminishing positive gains and occasional exceptional
rolls. Reuse this instead of adding another per-action counter. Existing cadence
scales positive generic effects but does not establish shared caps across
different actions or every typed command/domain-specific reward.

For new activity packs, choose explicit reward cadence by the nature of the
activity. A simple experience can provide one meaningful benefit per year;
repeated practice can provide bounded reduced gains; substantial projects
need elapsed years; high-stakes actions use owner-defined risk and reward.
Repeated intent may still be allowed for a legitimate new experience, but never
guarantees another stat gain. Shared reward buckets constrain equivalent actions
that affect the same broad outcome so the player cannot bypass caps by switching
buttons. Scope caps to the outcome rather than a mandatory global turns or
energy budget. Keep real costs and risks, make exhausted benefits obvious, and
preserve intentional emergency/recovery exceptions. Do not silently change
existing career or health balance during the navigation-only phase.

### Optional hobby-to-career progression

Use a small reusable pattern: try an activity → practice over years → develop
credible experience/portfolio → encounter an opportunity → choose whether to
accept or remain a hobbyist. Opportunity eligibility reads owner-owned skill,
history, age, health, exposure/relationships and relevant world context. Use
seeded discovery at sensible intervals, bounded eligible exposure, persisted
offer status/expiry and cooldown; no repeat-tap offer rerolls. The player can
decline without losing their current job or accumulated experience. The owner
checks the transition and any financial/time commitments when accepted.

Example later slices:
- Music: learn/practice, create and release a hobby-level recording, develop
  portfolio and audience, receive a possible label offer. Music can remain a
  side pursuit indefinitely. Current CreativeProjectSystem restricts music to
  performance/production careers, so hobby entry and ownership integration
  require an explicit later slice; do not pretend they exist today.
- Sport: recreational/school participation develops the same athlete-owned
  potential and skill signals; a credible record can lead to tryouts. Existing
  AthleteState is school-level only, so adult recreational and pro transitions
  require an explicit later slice.
- Crime: use existing criminal proficiency, legal exposure and justice owners.
  Success can develop experience, while failure can produce financial/legal
  consequences including incarceration; skill never guarantees immunity.
- Side income: continue work or school while pursuing small paid opportunities;
  credible experience or an exit can later support a founder transition.

Verify canonical/Activities route parity, same-year limits across equivalent
actions, next-year reset, no extra rewards via switching routes or save/reload,
skill progression without switching careers, simultaneous employment and
hobbies, accept/decline/expiry, risk consequences, and deterministic opportunity
replay. Do not implement career opportunities before the hobby vertical slice
supports them. Choose exact numerical caps during the relevant balance pass.

## Delivery phases

### 1 — Discovery hub and integration

See [Phase 1 delivery and verification](../Archive/Implemented-2027-01-01/ACTIVITIES_PHASE_1_DISCOVERY.md).
Introduce presentation route catalog and category home, initially populated with
existing leisure, social, wellness, creative, learning, side-income and crime
routes that pass availability checks. Keep specialized details in their owner
screens. Test fresh-life navigation, canonical-route parity, eligibility, social
targets, pending event/recovery constraints, accessibility and feedback.

### 2 — Everyday life

[Adaptive cadence pilot delivered](../Archive/Implemented-2027-01-01/ACTIVITIES_PHASE_2_CADENCE.md): four existing wellness and leisure actions use the new rules. Expand the content only after the pilot is balanced.

Expand leisure, social, fitness, creative hobbies and community activity through
small initial packs. Effects reference existing stats, health, social bonds,
personality, assets and cash. Add repeat guards, contextual reactions and
age-appropriate eligibility. Target roughly 20–30 meaningful new actions across
packs; scope is a target, not a feature-count quota.

### 3 — High-stakes choices and economic activities

[Activity cadence Phase 4 delivered](../Archive/Implemented-2027-01-01/ACTIVITIES_PHASE_4_CONSEQUENCES.md): the independent crime and side-income slice, following Phase 3 durable athlete practice.
Expand existing crime/legal integration and side-income experiences, then
personal-care purchases and outings. Route legal, financial, career and health
consequences through their existing owners. Test costs, failures, repeat limits,
legal outcomes, year settlement and recovery. Avoid duplicate crime or venture
engines.

### 4 — Persistent experiences
Introduce ongoing hobby progression only where useful, sports participation,
travel and optionally pets one vertical slice at a time. Require complete
entry, ongoing costs/consequences, exit/recovery and save migration. Connect
credible experience to future career eligibility without creating a grind exploit.

### 5 — Career expansion
Resume the earmarked backlog using lived activity history as appropriate:
sports → athlete, creative → performance, learning → occupations, side income →
founder. Keep existing career classes and gates authoritative.

## Acceptance gates

- Every visible category has at least one intentional playable route.
- Canonical and Activities entry produce identical state changes for the
  same seeded request; no duplicate charging, rewards or action allowance.
- Correct locked/unavailable state by age, finances, chapter, incarceration,
  recovery and pending decisions; do not expose unfinished destinations.
- New mechanics have owner-specific state, tests, save compatibility and
  seeded replay. Use tests covering success, failure and yearly consequences.
- Run feature audit and seeded playtest for integration/content changes; run
  performance gate after hot-path changes. Review human play/repetition,
  VoiceOver, large text, contrast, one-handed use and device Release traces.
- Do not measure success by the number of buttons. A normal life should offer
  varied meaningful choices without requiring the player to exhaust every category.

## Size evidence (local, not App Store estimate)

As inspected 2026-12-30: source directory about 2.7 MB, image asset source about
340 KB, historical simulator Release app bundles about 8.7 MB and 32 MB, recent
Debug simulator app about 95 MB including test plugins and frameworks.
DerivedData about 1.1 GB is developer build output, not shipped content.
No current device Release archive or App Store thinned size was measured.
Keep scenarios/actions data-driven and assets modest; a planning envelope of
20–100 MB installed for a mostly text/native game is plausible, not a measured
distribution size. Reassess with a device Release archive before beta.
