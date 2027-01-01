# Activities and school UI refinement

The default Life Dossier navigation now swaps Money and Life:

**Money | School/Career | Life | People | Activities**

Age Up remains its own control. The debug-only classic dashboard keeps its
four-domain navigation as a regression aid.

## Activities

- The directory uses a scrollable two-column category grid, with one column at
  accessibility text sizes. Opportunity decisions appear before the directory;
  ordinary suggestions follow it. Category tiles contain a title, an icon,
  and a short line describing what is inside. Fun and happiness are compact, side-by-side metrics when space permits.
- Selecting Crime opens its own ordinary activity page. The existing typed
  solo-crime commands use the same execution, availability, feedback and
  annual limit as before. Risk is qualitative rather than a numeric breakdown.
  No organization, equipment, career revenue or career rank is exposed here.
- Existing legal cases have a contextual link to the legal-case detail rather
  than opening the criminal career page. Criminal career management stays in
  Career's existing special-career screen. No new criminal mechanics.
- The preview toggle and long press remain for normal activities; major
  consequences continue to use the shared moment/outcome presentation.

## School and other domains

The high-school landing surfaces a single compact overview entry, the current
year and commitment, school status, and the sport enrollment/team entry above
the yearly school actions. Overview opens the detailed school report and
conditions. Choosing an eligible sport still uses the same required selection
event, then exposes the selected team immediately. Team actions and optional
scouting details remain reachable through the team entry. Normal school
actions, locked-action previews, and the shared outcome pipeline remain intact.
The college, education recovery and school-legacy cards now precede actions.

Money uses its exact cash/forecast/debt card instead of an additional repeating
overview strip. Career avoids displaying duplicate performance/burnout meters
when the metrics already appear in its overview. Action categories use visible
grid rows with an accessibility-size single-column fallback, instead of a
horizontally hidden selector. A persistent Actions shortcut in the adult domain
header jumps to the action list so it cannot be mistaken for absent content. Deep careers, ledgers, people details and the
existing simulation owners are unchanged.

No new save schema, domain state, balancing change or new career is introduced.
Full physical-device checks (including VoiceOver, large text, reach, and
human play) remain release work.

## P1: brand and first-screen density

- The supplied ringless navy-and-gold monogram is the universal 1024×1024
  AppIcon and OneLifeIcon asset. Navy headers and a restrained adaptive gold
  selection/tint connect the dossier to the icon; semantic teal, red, and
  warning colors retain their existing meanings.
- Current conditions show the highest-priority actionable condition in one
  compact row. All conditions expand on demand; each opens the same detail
  sheet with its context and targeted response options. No pressure is removed
  from the simulation or changed by expanding the list.
- The persistent dock reserves its own space in layout rather than overlaying
  scroll views. The scroll indicator now measures the content viewport without
  a second dock inset, and remains thin, noninteractive and hidden from
  accessibility navigation. The bottom content must remain above the vitality bar.
- Crime uses a supported shield icon; category symbols are validated against
  the system symbol catalog. Grid dimension normalization remains P2.

## P2: consistent tiles, locks, and condition language

- The bounded activities directory measures the natural height of every tile
  at its actual column width and uses the tallest height in the two-column
  layout, so titles/borders align without truncating descriptions. Accessibility
  text sizes use a single naturally sized column. Category order and routes
  remain unchanged.
- Every unavailable dossier action uses a neutral lock icon, including rows
  sharing a lock reason. Separate reasons remain visible when applicable;
  registered locked actions still open their existing requirement/effect sheet.
  Available instant actions retain their arrow and preview mode its eye.
- Conditions describe the concern rather than the inverse of a positive stat:
  Academic pressure, Skill gap, Recovery needs, Need for recreation, Limited
  cash reserves, and Relationship strain, among others. Condition identity,
  severity, ordering, response routing and simulation logic remain unchanged.
  Accessibility identifiers are stable pressure IDs rather than copy strings.

## P3: give Life Story an honest opening chapter

- A new playable life shows a compact opening chapter drawn from its generated
  circumstances, defining trait, optional talent and existing friend. It does
  not invent a birth event or add a history record.
- First-use action and Age Up guidance appears inside the opening rather than
  in separate hint blocks. Existing attention and recovery priorities remain
  authoritative.
- The opening yields to real activity history or yearly events; the full journal
  explicitly reports when it contains no recorded events. Opening context is
  derived from saved state, so it survives relaunch without a new save field.
- The classic dashboard retains its previous opening treatment.

## P4: interaction continuity and validation

- Annual settlement now appears inside the Life feed instead of on top of
  the header. It scrolls with the story, remains skippable, and preserves the
  existing exact cash endpoints and one-second presentation. Reduce Motion
  and VoiceOver continue to show the settled result without the animation.
- Explicit navigation to another primary domain clears the previous page's
  transient feedback, avoiding unrelated banners and subsequent layout shifts.
  Actual cash, journal entries and simulation state remain unchanged.
- Added a debug-only dark appearance fixture and coverage for domain routing,
  sheet return, incarceration, and required health recovery. Existing smaller
  phone tests cover maximal Dynamic Type, scroll endpoints, late-life
  retirement pressure, motion, annual decisions, and the terminal review.
- Palette math: dark card text 11.73:1, secondary text 7.88:1, gold on navy
  10.65:1, profile text 11.36:1, card stroke against card 4.47:1.
  No semantic or brand color replacement was needed.

### Age Up timing (Release host, 2026-12-31)

Three optimized host runs, 250 ticks each: median run p50 **0.340 ms**;
median run p95 **0.385 ms** (individual p95s 0.385, 0.435, 0.376 ms);
largest observed tick 0.626 ms. The timed interval includes the synchronous
simulation and persistence enqueue, not the asynchronous disk write, SwiftUI
rendering, or the optional **1,000 ms** animation.
All absolute host performance budgets passed. Relative to the recorded host
baseline, the year p95 was 0.331 ms previously and remains within its
regression threshold. Local JSON save/load p95s of 3.958/2.460 ms exceed the
recorded 2.180/1.540 ms comparative limits; both remain below the 50 ms absolute
budgets. Do not treat host measurements as physical iPhone latency.

- Recovery card accessibility now contains its child button instead of
  overwriting the stabilization action's identifier. Health in the vitality
  bar reports required recovery ahead of the longer-term mortality label.
- Dark mode was visually reviewed on iPhone 17e screenshots of all five adult
  primary domains. Money's first instant action is still below the fold on
  that device; the visible progress indicator and Actions jump allow navigation
  without dock overlap. This remains a density tradeoff rather than an
  inaccessible action.

P4 verification: 19 distinct focused UI journeys passed on iPhone 17e
across the main and targeted runs, including the recovery rerun after the
accessibility fix. Three Release host performance runs passed absolute
budgets. Human playthroughs, physical-device latency, VoiceOver use on
hardware, and the comparative JSON persistence regression remain open.
