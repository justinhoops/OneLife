# Later life plan — 2027-01-01

Status: L1–L3 are implemented (see below). L4 and L5 are proposed. Based on source reading, not a playtest.

## What exists

- The Legacy stage starts at 65 (`LifeStage.stage`). Lives end by 92 at the latest.
- Before L1, every employed character retired automatically at 65, except an active politician.
- Retirement pays a flat $15,000 pension plus a draw from savings (`EconomyPolicy`).
- `prepareRetirement` (55+) and the `retirementIdentity` story arc (60+, retired).
- Mortality pressure with warnings, and a `family-bereavement` event.

## Gaps

- No choice about when or how to stop working.
- No death of a partner, parent, sibling or friend found in source. Partners and family contacts have no age.
- No grandchildren.
- No loss of independence or need for care.

## Phases

Each phase ships and is played before the next.

### L1 — Retirement is a choice
- Stop the forced retirement at 65. Offer retire, go part-time or keep working, from 60.
- Pension depends on the age claimed. Working longer raises burnout and health risk.
- `retirementReadiness` changes how hard the first retired year is.
- Done when: all three paths work, existing retired saves load unchanged, and money totals match state.

Implemented 2027-01-01 (save v73):
- `retire` action from 60 (`RetirementRules`). No forced retirement. Part-time uses the existing action (normal careers only).
- Pension: $10,500 claimed at 60, $15,000 at 65, $18,750 at 70. The first claim age is kept.
- Working at 65+ (not part-time) adds 3 burnout and costs 1 health a year.
- Readiness under 40 costs fun and health on retiring; 60 or more adds fun.
- Blocked while in office, in prison or owning a company. An unemployed character with a work history can retire.
- Still open: Xcode build, UI tests and a human playtest.

### L2 — Loss and grief
- Give partners and family contacts ages, filled deterministically for old saves.
- Add yearly mortality for them on its own random stream.
- Add widowhood and a grief period that eases with time and contact.
- Done when: the dead are remembered in history and Life Review, and no action or event can target them.

Implemented 2027-01-01 (save v74):
- `LossSystem`: yearly odds from 1 in 1,000 under 40 to 90 in 1,000 in the eighties, on its own stream per person and year. Ages are derived, not stored.
- The dead move from partner and contacts into `FamilyState.memorials`.
- Grief costs fun and health while high and eases each year, faster with someone close.
- Shown in the year summary, the Family sheet and Life Review. No new popup.
- Not covered: friends and other cast members, children, and inheritance.
- Still open: Xcode build, UI tests and a human playtest.

### L3 — Grandchildren
- Adult children may have children of their own, resolved lazily.
- Visiting, helping with money and giving care use existing actions where possible.
- Done when: estranged and close children lead to visibly different outcomes.

Implemented 2027-01-01 (save v75):
- `GrandchildSystem`: adult children aged 22–40 may have up to three children, on a separate stream per child and year.
- A close child (60+) shares the birth and the grandchild starts close. A distant one (under 35) means hearing secondhand, and it costs fun.
- `callChildWithoutAdvice` and `sendMoneyQuietly` now also apply to any adult child with children. `caregiving` minds grandchildren under 12 when nobody else needs care.
- Shown in the year summary, Family sheet and Life Review.
- Still open: Xcode build, UI tests and a human playtest.

### L4 — Independence and care
- From 75, poor health can limit work, driving and moving.
- Choose care at home, with family, or in assisted living, each with a cost in money and relationships.
- Done when: every choice is affordable in some form and none dead-ends a life.

### L5 — Ending and legacy
- Choose what matters in the last years: mend a relationship, mentor, give, or spend.
- Life Review reports the choice and who was there.

## Rules for every phase

- Domain owners keep their state; register yearly work through `YearlyDomainRegistry`.
- Save version, migration default, replay and save round-trip tests.
- Show results in the feed or in place, with no immersion-breaking popups. AGENTS.md Codex V asks for modals on major changes, so settle that before L2.

## Open decisions

Proposed defaults in brackets.

1. Can a partner die before 65? [Yes, rarely]
2. Is there a forced retirement age? [No]
3. Continue playing as a child or grandchild after death? [Not in this plan]
