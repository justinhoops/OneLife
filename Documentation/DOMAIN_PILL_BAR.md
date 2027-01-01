# OneLife — Domain Pill Bar (Sub-Navigation)

**Status:** Permanent. Universal contract. The shared bar, the Work pills, and the Assets pills are in the game. Diamond rows use the relative cost tiers. Sports team and production company follow the lived-path gate.  
**Date:** 2026-10-24  
**Owner:** COO  
**Purpose:** Single source for the horizontal category switcher inside a domain. One shared component. Each domain supplies its pill list and the filtered content. The visual skin matches the product UI when that UI is built. The contract does not change per domain.

---

## Universal contract

One pill component serves every domain that needs internal categories. A domain that has no high-value split stays a single view or a set of cards and does not get its own bar.

The component owns the bar. A domain owns only the data:

- An ordered list of at most 5 pills. Each pill has an icon, a short label, and a stable identifier.
- The selected pill for this session.
- The overview or filtered list rendered under the selected pill.
- Actions drawn from `DomainActionRegistry`.

The component applies one visual treatment to every domain:

- A rounded, floating bar sitting above the domain content, in the thumb zone.
- Each pill shows an icon and a short label.
- The selected pill uses a solid accent fill with white or primary text.
- Unselected pills stay subtle.
- Selection moves with a spring animation, matched geometry or the equivalent.
- Tap targets stay strong. Each pill has a VoiceOver label and an identifier. Type can grow without clipping the bar.

---

## Pattern

- The bottom dock stays the main domains: Life, Careers/Work, Assets, Family, and the rest.
- Entering a domain shows that domain’s pill bar above its content.
- The first pill is that domain’s Overview: the glanceable summary and the primary actions. Assets titles this pill Overview. Careers titles it Normal, because the regular-jobs list is the glanceable root.
- Tapping the domain root, or the Life escape, selects the first pill.
- A domain keeps at most 4 or 5 pills. Deeper material goes into cards, or stays hidden until the life makes it relevant.
- The last selected pill can be remembered lightly for the session. It is not save state.

---

## First Domains

### Careers
Pills: **Normal | Special | Diamond**

- **Normal** — regular jobs.
- **Special** — categorized special tracks. Only show tracks the player can enter or is already on.
- **Diamond** — categorized diamond paths, filtered by the relative gates below. Hidden until relevant.

### Assets
Pills: **Overview | Vehicles | Property | Jewelry | Other**

- Overview — net worth, quick stats, shop/buy entry.
- Vehicles, Property, Jewelry, Other — filtered inventory + domain actions.

Other domains (Family, Health, and the rest) use this same component only when they have clear, high-value categories. Otherwise they stay a single view or a set of cards.

The bar exists so a domain stays glanceable. The player does not scroll a flat list of every job, every asset type, or every diamond path. Options appear because of the life they lived.

---

## Relative Gates (No Fixed Numbers)

Entry and visibility use relative checks against the player’s current life, not hardcoded thresholds.

**Hard gate (resource or proof)**  
- Liquid capital or recent exit proceeds cover a **sector-relative runway** (lean / moderate / heavy tier derived from the sector’s cost profile and the player’s current burn/lifestyle).  
- Or a prior successful exit / high-reputation special-career outcome exists.  
- Inheritance can satisfy capital but sets an “unproven capital” flag (higher early scrutiny, lower investor willingness until execution improves).

**Soft gate (experience)**  
- Relevant special-career history exists, or matching skills/performance are already treated as credible by the systems.  
- Path appears even if capital is short; player enters undercapitalized (higher pressure, same systems).

Passing either gate makes the path available. Strength only affects starting conditions (clean vs undercapitalized + higher volatility).

---

## Diamond Pill Visibility Rules

The Diamond pill never shows a flat or fully locked list.

- Always visible (static): obvious entry points (e.g. Founder) plus anything current capital or an active special track already qualifies for.
- Capital-tier match or recent exit → capital-gated sectors appear.
- Relevant special-career history or strong matching skills → soft-gate paths appear (marked undercapitalized if capital is short).
- Paths that require a specific lived special career stay completely hidden until that history exists (no “locked” spoiler badges).

Empty state when nothing qualifies: short line (“Build capital or finish a special career to see more paths”). No long disabled list.

Same rules apply to flavored diamond entries. Sports team surfaces after a meaningful graduated athlete record. A production company surfaces after a performance career. Agency leadership after a justice special is still open. They are not separate trees; they surface only when the matching conditions are met.

---

## Implementation Rules

- Pull all actions from `DomainActionRegistry`. No hardcoded buttons.
- Content under each pill is the filtered list or overview for that category.
- Diamond (and any filtered pill) computes its list from current capital signals, special-career flags, and skills at display time.
- Keep thumb zone and Glance Rule: pills sit in the natural reach area, Overview answers “where am I / what can I do” in <2–3 seconds.
- Console check: `pill careers diamond` and `pill assets other` print the filtered list. `pill reset` returns both domains to the first pill.
- Late-game compact mode must still work; pills do not add vertical clutter.
- Accessibility: each pill has an identifier and label; dynamic type safe.

---

## Files / Ownership

`DomainPillBar` draws the bar. `DomainPillCatalog` decides which pills and rows a life can see. Work and Assets are the first two callers. Later domains use the same component and the same visual skin.

The console command is `pill careers|assets [id]` and `pill reset`. Opening Work or Assets starts on the first pill. The selection stays while that screen is open.

- Shared pill component.
- Domain views that supply a pill list and filtered content.
- Eligibility computation that reads existing capital, special-career state, and skills. No new scoring system.
- Update this doc and the Diamond & Special Career Framework when the pattern or gates evolve.

---

## Success Criteria

- Entering Careers or Assets shows the correct pills immediately.
- Diamond list only contains paths the current life can actually reach or is close to.
- No fixed dollar or year numbers appear in gates or UI.
- Core flows stay ≤2 taps; Life escape always returns to root.
- Build + console validation green before visual polish.

This is the permanent pattern for domain sub-navigation. Follow it for every new category split.
