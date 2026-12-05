# Slice 4 — Health Actions QA Matrix

**Status:** Generic iOS Simulator build passes; action-specific tests and manual UI review were not run in this turn

| Action | Eligibility | Expected domain result | Recording |
|---|---|---|---|
| Build a Healthy Routine | Health grid | Physical/mental wellbeing modestly up; body load down | Action outcome, DomainNote, ledger pulse |
| Train Hard | Health grid | Better gain when rested; smaller gain and greater body load when strained | Same instant path; fixed state/seed deterministic |
| Skip Sleep for Work | Employed + Medium/High workload | Wellbeing down; body load up | Locked when eligibility clears |
| Take a Mental Health Day | Medium/High body or workload pressure | Mental wellbeing up; body load and burnout-thread pressure down | Hidden/locked below pressure threshold |
| Binge Drink | Age 21+ | Play/cash movement; wellbeing down; body load and addiction pressure up | Locked below age gate |

Manual follow-up: check action cards and long-press previews at standard and accessibility text sizes; confirm new actions remain in the existing two-column grid and no view-owned calculations were added.
