# High School → College → Pro Sports Pipeline

**Status:** Planning reference; implementation is deferred until the active base-sandbox gates and the preceding roadmap work allow the Athlete slice to begin.

## Goal

Make athletic potential and sustained effort matter before professional play. High school establishes most of the player's developmental trajectory, college or an alternative path refines it and creates exposure, and pro entry pays off the earlier choices. The result should feel authored and consequential without simulating every practice, game, or recruiting conversation.

The success test is simple: players should be able to recognize that their high-school effort, health, academics, coaching, and circumstances changed which college and professional opportunities opened.

## Design principles

- **Potential sets a ceiling; it does not promise an outcome.** Consistent work, coaching, health, and variance determine how much of the ceiling is reached.
- **High school is the highest-leverage development period.** A strong season can create recognition and offers; neglect, poor fit, or injury can close doors.
- **College refines and exposes.** Program prestige affects development and visibility, while academics, behavior, health, and team role create costs and risks.
- **Support several believable routes.** Elite early exit, scholarship, preferred walk-on, walk-on/JUCO grind, family-funded enrollment, and direct developmental/minor-league entry should remain viable in the right circumstances.
- **Keep the simulation compressed.** Offer a few meaningful instant actions and authored yearly outcomes; do not build a recruiting, roster, or match-management simulator.
- **Keep potential mostly hidden.** Communicate through coach and scout language, trend summaries, and an optional Scouting Report. Do not add raw potential to the main glance strip.
- **Preserve domain ownership.** Athlete state holds data; athlete systems own development and pathway resolution. The orchestrator sequences systems. Health, Finance, Relationships, Fame, and Education retain ownership of their own state and accept typed consequences or provide bounded snapshots.
- **Keep player-facing information glanceable.** Headline first, compact impacts, and no more than three choices for narrative events. Put detailed scouting information behind an explicit inspect action.

## Scope and sequence

Build in three ordered slices. S-HS is the foundation and should be the first implementation slice. S-College depends on the high-school outcomes and entry data. S-Pro extends the existing athlete path after the pre-pro pipeline is validated.

### S-HS — High-school development

#### State and inputs

Extend the athlete model or add a focused high-school athlete state for:

- sport and active participation years;
- natural potential, seeded at character creation or early adolescence and hidden during normal play;
- current skill/form and a bounded work-consistency history;
- injury exposure and recovery status, using Health as the authority on health;
- coach relationship/quality and team role (bench, rotation, starter, star);
- school eligibility pressure and family support/pressure inputs.

Avoid duplicate ownership of money, family relationships, health, or fame. Read the minimum needed inputs through snapshots or typed outcomes.

#### Instant actions

Offer a small, age-appropriate set of actions such as extra practice, film study, strength work, rest/protect the body, play for the coach, and skip a session for school or social balance. Actions should trade time, energy, health risk, coach trust, academic standing, and relationships. Reuse the instant-action registry, momentum, and reaction pipeline.

#### Yearly resolution and outcomes

Athlete development should respond to potential, recent consistency, health, coaching, role, and seeded variance. Work can improve development but must not guarantee an elite result. A standout season can produce local recognition, college interest, accolades, and known-for tags. A season can also produce an injury setback, academic eligibility warning, reduced role, or family pressure/support.

Resolve role and recognition from current performance and relevant context; do not expose the hidden potential value as a direct UI stat. Use the existing Fame Web for bounded early cultural fame and tags such as “State Champion” when justified.

#### Player feedback

Use short coach notes, journal entries, and year summaries to signal direction (“your consistency is drawing attention,” “the staff worries about your recovery”). Offer an optional Athlete Profile / Scouting Report with a qualitative ceiling range, current form, interest level, and risk flags. Gate detailed scouting information behind explicit inspection.

### S-College — Entry paths, development, and offers

#### Entry resolution

At the end of high school or during the early college-age window, derive opportunities from performance, potential signals, academics, sport-specific rules, and family resources. Support these routes where justified:

- professional entry when the sport permits and the player qualifies;
- high- or mid-prestige scholarship / partial scholarship;
- preferred walk-on or true walk-on;
- JUCO or another lower-visibility development route;
- family-funded enrollment when resources make it plausible;
- direct developmental or minor-league path.

Present a small set of concrete options when multiple offers exist. Do not make wealth a free shortcut: family-funded entry needs an appropriate cost and should not guarantee playing time or pro success.

#### College state and actions

Track program prestige, role, eligibility/grades, performance, coach standing, and offer/scout interest in the athlete domain. Prestige should multiply development and visibility without erasing the value of work or health. Available actions can include extra training, recovery, media, academic focus, team bonding, and a risky edge/PED temptation. Grades and behavior can reduce role, cause suspension, or end enrollment.

After one or two years, allow a transfer-portal-style decision when credible offers exist. Transfer outcomes should weigh role, development, prestige, fit, and academic standing; avoid a full roster-management loop.

#### Scouts and consequences

Scouting signals progress from soft journal cues (“scouts were at the game”) to concrete offers or draft interest when justified by sustained performance and potential. Grades, behavior, PEDs, and unmanaged injury can lead to benching, suspension, dismissal, lost offers, or a changed development route. College setbacks should have lasting but recoverable consequences where appropriate.

### S-Pro — Entry and professional continuation

Resolve professional entry through sport-appropriate draft, free-agent, international, or developmental call-up outcomes. Make agent hiring available at a sensible entry point; agent quality can affect contract terms, trade leverage, and endorsement protection, but should not guarantee success.

In-league, use form, durability, and coach favor to shape role and starting opportunities. Trade requests should be agent-mediated and carry relationship/team-friction risk. Extend existing PED and discipline logic to team suspension or release outcomes. Preserve the existing athlete mechanics: peak curve, durability, personal brand, doping/edge, accolades, instant training/media/recovery actions, and Fame Web integration.

Feed professional outcomes into family impact and Life Review. Resilience and life stance should color recovery and grind costs: driven focus may accelerate development while raising burnout or injury exposure; careful focus protects the body while slowing a ceiling chase. Grounded/resilient character differences should remain consequential without predetermining the result.

## Domain integration

- **Orchestration:** GameState/LifeSimulator sequence eligible athlete phases during the yearly tick; an active/influential registry can hibernate Athlete outside the relevant age/path. Orchestration does not calculate athlete development.
- **Athlete:** Own sport participation, development variables, role, eligibility signals, recruiting/progression state, and bounded sports history.
- **Health:** Own injury, recovery, and physical health. Athlete reads health context and submits typed training/injury consequences.
- **Education:** Own school/academic status if an Education domain exists at implementation time; otherwise keep eligibility inputs narrow and avoid a duplicate transcript system.
- **Finance / Relationships:** Supply bounded snapshots for affordability and family support; own all resulting cash and relationship changes.
- **Fame / Narrative:** Accept justified recognition and known-for outcomes; produce concise feedback without exposing hidden potential.
- **Policy:** Supply sport- and region-specific rules as modifiers or policy data rather than hard-coded cross-domain constants.

All random outcomes must use the deterministic seeded random source and remain replayable. Persist new state with explicit versioned migration defaults. NPC scouting or non-essential athlete resolution should remain lazy unless the player interacts with it or it materially affects an event.

## Presentation contract

- Main glance: show only the player-relevant current status, role, and a compact trend; never raw potential.
- Domain overview: summarize form, role, eligibility pressure, and interest using color only for meaningful positive/negative state.
- Detail: Athlete Profile / Scouting Report exposes qualitative ceiling, current form, coach/scout signal, and risk flags on demand.
- Events: 5–7 word headline where practical, compact impact bullets, and at most three choices.
- Actions: primary controls remain thumb-reachable and use the existing instant-action density and interaction language.

## Balance and authenticity constraints

- Strong effort raises odds and trajectory but does not guarantee elite status.
- High potential without work, health, or opportunity can fail to convert.
- Lower-prestige and walk-on routes retain credible breakout possibilities, with lower average development and visibility.
- Scholarship and family-funded routes have meaningful costs or obligations without turning family wealth into a guaranteed pro pipeline.
- Injuries and academic/behavior problems can redirect a career; avoid one bad event making the entire route unrecoverable by default.
- Professional wealth remains governed by the existing anti-exploit economy principles. Salary, fame, and endorsements must not create an automatic zillionaire trajectory.
- Every mechanic must pass the Continuity Check: it should feel like the same game, with compact choices and domain-specific consequences rather than a second job.

## Success metrics and acceptance evidence

The slice is ready to expand when:

1. Multiple seeded lives show that high-school work, potential, health, coaching, and academics change development and available entry paths.
2. High effort improves outcomes statistically without guaranteeing elite results; low effort and injuries can plausibly limit conversion.
3. Scholarship, walk-on/JUCO, family-funded, early-pro, and developmental routes have distinct costs, visibility, and plausible success cases.
4. Qualitative feedback lets players understand trajectory without revealing raw potential on the main screen.
5. Deterministic replay and save migration hold across the new athlete states and outcomes.
6. Athlete logic remains within its domain; yearly orchestration only sequences systems and passes inputs/results.
7. The UI preserves the glance rule, summary-to-action pipeline, and one-handed interaction density.
8. Playtests can identify at least one case where high-school effort changed which college or pro opportunity became available.

Automated seed coverage can establish outcome spread and replay stability; it cannot replace human review of whether the trajectory feels understandable and fair.

## Open decisions before implementation

- Which sports receive sport-specific early-entry and one-and-done rules in the first release? Prefer one compact sport-policy table over separate recruiting engines.
- How much scouting detail is available on the profile, and when does that report unlock?
- What are the qualitative ceiling bands and language, and how noisy are coach/scout evaluations?
- Which existing state owns academics and eligibility at the time this slice begins?
- How should parent-funded enrollment draw from the current Finance and family model without creating a wealth exploit?
- Which agent quality tiers are justified, and which contract/endorsement outcomes can the existing economy support?
- What persistence schema version and athlete lifecycle boundary apply when implementation starts?

## Implementation order

1. Audit the existing athlete mechanics, action registry, Fame Web, health inputs, save schema, and active roadmap gates.
2. Implement S-HS state, actions, yearly resolution, feedback, and focused deterministic coverage.
3. Validate high-school outcome spread and player comprehension before starting S-College.
4. Implement entry paths and the college year loop, then validate offers, eligibility, transfers, and route balance.
5. Extend the validated path into S-Pro entry and league depth, reusing existing athlete state and systems.
6. Record completion evidence and update the active roadmap only when the relevant gates are satisfied.
