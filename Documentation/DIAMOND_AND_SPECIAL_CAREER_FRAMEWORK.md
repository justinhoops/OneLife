# OneLife — Diamond & Special Career Framework

**Status:** Permanent (framework locked for planning)  
**Date:** 2026-10-24  
**Owner:** COO  
**Purpose:** Single source for how special vs diamond careers work, entry gates, progression from light/special into diamond, and how new paths (including founder sectors and post-special transitions) are added without scope explosion.

---

## Core Definitions

**Special careers**  
High-agency, high-variance tracks that a player can enter with modest capital or relevant experience. Examples already in the game: Athlete, Crime/Shadow, Creator, Politics, Military, light founder ventures.  
They are detailed enough to feel like a real chapter of life, but they are not the upper-echelon logistics layer.

**Diamond careers**  
Upper-echelon tracks. More detailed simulation, higher earning ceiling, logistics-heavy at the top (team, capital allocation, board/heat, product or operational stage, personal legend).  
You earn a lot of money if you succeed. They are the natural progression target from successful special careers.

**Light ventures**  
The experience-and-capital builders that sit on the special tier (or even a strong regular career). Food truck, small service business, indie project, early side hustle. Sell or scale them to clear a diamond gate. They hibernate cleanly and cost almost nothing when inactive.

---

## Entry Gates (Soft + Hard — No Fixed Number)

The gate is a relative check against the player’s current life. There is no “need $500k” and no “need 10 years experience.” The simulation already tracks the things that matter. At the moment the player tries to start or acquire a path, the check asks whether this life has produced enough of the right signal for this path.

**Hard gate (resource or proof)**  
- Compare liquid capital, or recent exit proceeds, against a sector-relative baseline. Lifestyle burn is this life's essential cost, floored at the essentials constant. Lean asks for 18 months of that burn. Moderate is four times that window (72 months). Heavy is sixteen times (288 months). An acquisition asks for one and a half times the start window. The dollar amount is derived at entry and is not stored.  
- Or the player has a prior successful exit or a high-reputation special-career outcome. That outcome is a flag plus a simple strength: modest, solid, or major. It is not a point total. The flag does not retune runway, heat, traction, or legacy leverage.  
- Inheritance can satisfy the capital side and sets an “unproven capital” flag. Early scrutiny is higher and investor willingness is lower until execution improves.  
- A food-truck exit can clear a small tech seed. It does not clear car manufacturing or pharma.

**Soft gate (experience)**  
The signal is history or credibility, not a score.  
- Relevant lived history exists. A meaningful graduated athlete record opens team ownership. A performance career opens a production company. A light founder venture opens a bigger founder path.  
- Founder history plus an established or senior rank plus skill 60 opens every founder sector undercapitalized. It does not open team ownership or a production company. Skill 75 with no founder history opens only the lean founder sector, undercapitalized, and charges no cash stake. A matching lived path plus that same rank and skill opens its own sector undercapitalized.  
- When the soft gate passes and capital is short, the path still appears, per the visibility rules, and the player enters undercapitalized. Pressure is higher. The systems stay the same. A soft yes does not unlock an acquisition.

Passing either gate is enough. The strength of that yes sets the starting conditions: a clean start, or an undercapitalized start with higher volatility. It is not a second pass/fail score. Passing both gives the cleanest start.

**How the check stays number-free**  
- A sector carries a relative cost tier: lean, moderate, or heavy. It does not carry a dollar amount.  
- At entry the game asks two questions. Does this player’s liquid capital or recent exit cover a lean, moderate, or heavy runway given their current lifestyle and the sector tier? Does this player have a relevant special-career flag or strong matching performance?  
- If either answer is yes, the path is available.  
- No global number appears in the gate. The player feels that what they have done is enough, or that it is not yet.

**Volatility rule**  
Diamond careers are more volatile on a soft-gate or undercapitalized entry: higher early failure pressure, stronger downside on bad years, faster upside if execution is good.  
Life shape still modulates that start. `.careful` is the grounded temper and makes an undercapitalized start harsher. `.driven` is the resilient temper and absorbs more early heat. There is no separate LifeResilience type.

---

## Founder-Specific Entry

When a gate is cleared the player chooses:
- Start a new path (pick sector).
- Acquire an existing company/path (higher capital or stronger proof; inherits some stage, team, and heat).

---

## Progression Model

Natural ladder (cheap to implement because shared mechanics + hibernation):

1. Regular or light/special venture → build capital, skills, reputation, founder-history flag.  
2. Soft or hard gate into diamond.  
3. Diamond = logistics layer (hiring, capital allocation, stage management, personal legend, Fame Web leakage, family spillover).

Examples of special → diamond transitions that reuse existing systems:
- A meaningful graduated athlete record → sports team (diamond). Cash alone does not open it.  
- A performance career → production company (diamond). Cash alone does not open it.  
- Light founder venture → sell → diamond sector.

---

## Industry Framing (Founder Umbrella)

Most mechanics stay shared (core static actions, yearly pressure loop, Fame leakage, family spillover, resilience flavor, instant reactions). Sector only changes the relative cost tier (lean, moderate, or heavy), the product or operational stage curve, and flavor notes. Adding a sector is cheap.

**Diamond (capital- or proof-gated, logistics-heavy):**
- Car manufacturing
- Semiconductor / AI
- Pharmaceutical
- Robotics
- Consumer electronics
- Video-game manufacturer

**Special / light (experience builders):**
- Food truck / small retail / service
- Indie game developer / early tech side project
- Other modest ventures

Video-game ladder (later pass): regular/indie → special lead/dev studio (ship games yourself) → diamond manufacturer (hire team, ship consoles, logistics).

---

## Categorization & UI (Careers Domain)

The shared pill pattern for every domain is [DOMAIN_PILL_BAR.md](DOMAIN_PILL_BAR.md). One component draws the bar. Work uses Normal, Special, and Diamond. Assets uses Overview, Vehicles, Property, Jewelry, and Other. The Diamond rows are the paths this life can open under the relative tiers, with no dollar figure on the row.

Careers domain uses the pill-style bar: **Normal | Special | Diamond**.

- **Normal**: standard jobs.
- **Special**: categorized special tracks (Athlete, Crime, Creator, light ventures, etc.).
- **Diamond**: categorized, but mostly locked / hidden by default.

**Visibility rules (dynamic + static)**  
The Diamond pill reads the same two relative checks as the gate. The player only sees diamond careers they are currently eligible for or close to. Options appear because of the life they lived.

- Always visible (static): a few obvious ones (Founder entry, any path that matches current capital or an active special track).
- A capital-tier match or a recent exit makes capital-gated paths appear.
- Relevant special history or strong matching skills makes soft-gate paths appear, even when capital is short. They show as available and undercapitalized.
- Paths that require a specific lived career stay hidden until that history exists. Team ownership surfaces after a meaningful graduated athlete record. A production company surfaces after a performance career.

Hidden paths are not teased with “locked” badges that spoil the list. They simply do not appear until the life makes them relevant. This encourages multiple playthroughs and different strategies.

**Flavor careers**  
DEA/FBI-style, team ownership, production companies, etc. are not separate career trees. They are flavored diamond (or special→diamond) entries that reuse the same core loop. Visibility follows the same rules: they appear only when the matching special career + capital/experience conditions are met. Categorization keeps the Diamond pill glanceable even after many paths exist.

---

## Flavor Careers (DEA / FBI and similar)

Not required for launch.  
Post-launch they fit as either:
- A dedicated justice/law-enforcement diamond (or strong special) that opposes the existing Crime track, reusing heat/notoriety/Fame Web in reverse, or  
- A lighter special track that can later promote into a diamond “agency leadership” logistics layer.

Same soft/hard gate rules apply. Shared mechanics keep the cost low.

---

## Implementation Notes

- All new paths hibernate when inactive (Codex III).  
- Reuse DomainActionRegistry, InstantReactionCoordinator, FameProfile propagation, LifeResilience, and adult-child spillover.  
- Multiple passes are expected: lock gates + light-vs-diamond split + 2–3 diamond sectors first, then expand.  
- No new god-object logic. Sector differences stay in data and light modifiers.

---

## First Pass (shipped)

Targets 1, 2, and 5 are in the game. Save version 56 stores the founder books. Missing keys decode as no sector and zero pressure. Relative tiers are derived at entry and add no save fields.

**Sectors.** Video-game manufacturer is lean, consumer electronics is heavy, and car manufacturing is heavy. Sports team is heavy. Production company is moderate. Semiconductor / AI, pharmaceutical, and robotics are not built. The first pass used fixed dollar baselines ($25,000, $100,000, and $400,000). Those constants are superseded. A soft gate does not unlock an acquisition.

**Consumer electronics products.** The heavy sector requires the full heavy capital runway; the skilled-record undercapitalized exception does not open it. An established or senior normal-career developer, designer, electrician, or mechanic with skill 60 can enter at the moderate runway. Established or senior consultants and independent contractors can qualify through technical focus progress 50 and skill 60. This discount applies to founding only; acquisition still requires the full acquisition runway. The company opens phone, computer, tablet, console, smartwatch, VR/AR headset, and audio product lines. Each line requires a separate capital commitment. The Work product evaluator forecasts demand, startup capital, annual revenue, operating costs, and a profit range before launch. Annual results use the seeded career stream and return profit or loss to company capital.

**Gates.** Lifestyle burn is `max(EconomyPolicy.essentials, EconomyCalculator.essentialCost)` for this life and this world's living-cost modifier. It does not read the finance ledger. Lean is 18 months of that burn, moderate is 72, and heavy is 288. Acquisition months are the start window times 3/2. Liquid cash or an exited light-venture `companyCash` clears a founder sector whose tier that capital covers. A lean-sized exit opens video games and stops there. Inheritance counts as capital and sets unproven capital when proven capital stays below the bar. Founder history is the entrepreneurship special, or a venture already on the career. Founder history plus an established or senior rank plus skill 60 opens every founder sector undercapitalized. Skill 75 with no founder history opens only the lean founder sector, undercapitalized, with no cash stake. Hard capital alone opens the founder sector whose tier it covers. Team ownership and a production company stay closed on capital alone. The live gate does not read `CareerOpportunityCatalog` dollar rows. Player-facing lines name the tier and carry no dollar amount.

**Record strength.** Lived special history is required. That history is founder history, a meaningful graduated athlete record, or the performance special. An unranked record is modest. Senior rank with reputation and special momentum at the diamond minimums is major. Skill 60, or an exited venture, is solid. Any other lived record is modest. The flag is stored on the terms and does not change the start numbers below.

**Start.** A funded start has runway 4, heat 18, traction 20, legacy leverage 10. An undercapitalized start has runway 2, heat 42, traction 8, legacy leverage 4. An acquisition has runway 5, heat 28, traction 45, legacy leverage 12, and is never undercapitalized. Unproven capital adds 16 heat. There is no LifeResilience type. Life shape `.careful` is the grounded temper and, on an undercapitalized start, shortens runway by 1 (floor 1) and adds 14 heat. Life shape `.driven` is the resilient temper and cuts 12 heat off that start. The stake is charged once by the domain. The registry cash range stays `0...0`.

**First year.** It runs only when a sector is set and `diamondYears` is 0, on the career stream. Chance is `48 + skill/5 − heat/8`, minus 12 if undercapitalized, minus 8 if grounded, plus 8 if resilient, clamped to 8...88. A hit raises traction by 16 if undercapitalized, otherwise 8. Heat falls by 2 if the capital is unproven, by 10 if resilient, otherwise by 6. Only a funded hit adds a year of runway. A miss cuts traction, raises heat, and spends a year of runway. Unproven capital adds 6 more heat and the note "Investors treated the money as unproven." Runway at 0 adds 10 heat and the bullet "The runway ended in the first year." The career stays. Legacy leverage, heat, and traction stay inside 0...100. Later diamond years keep the older legacy-leverage swing.

**Light tier.** `VentureSystem` does not advance a venture while the career class is diamond. The venture stays on the career and resumes if the class leaves diamond.

**Still open.** Agency-leadership diamond and the three unbuilt sectors remain open. Fame Web, family spillover, and InstantReactionCoordinator are not part of this pass.

---

## Next Planning Targets

1. Concrete first-year pressure loop for an undercapitalized diamond founder entry. **Shipped** in the first pass.  
2. Minimal sector list to ship with the first diamond founder implementation. **Shipped:** video games, consumer electronics, car manufacturing. Sports team and production company shipped with target 4.  
3. Careers pill bar (Normal | Special | Diamond) and the Assets pills. **Shipped** in Work and Assets. The pattern is [DOMAIN_PILL_BAR.md](DOMAIN_PILL_BAR.md). Diamond rows follow the relative gate.  
4. Post-special transitions. **Shipped** for two entries. Sports team is heavy. It requires a graduated high-school athlete record with at least one season and a role or result beyond the bench: starter, star, an accolade, or college interest. Capital, athletic talent, a bench-only season, and an athlete still in school do not open it. A ranked record with skill 60 opens it undercapitalized. Production company is moderate. It requires the performance special, entered from a ranked normal career and a persisted arts activity. Capital alone does not open it. The same ranked skill-60 record opens it undercapitalized. Neither entry is a sport simulator or an acting simulator. Agency-leadership diamond stays open.  
5. Replace the first pass’s fixed sector dollar baselines with lean, moderate, and heavy cost tiers, compared with the player’s current lifestyle burn. A special-career outcome is a flag plus a strength (modest, solid, or major). **Shipped.** The flag does not change the pinned start numbers.

This framework is the law for all future special and diamond career work. Update it when the model evolves.
