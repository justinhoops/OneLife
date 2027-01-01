# Slice 4 — Health Actions Engineering Notes

**Status:** Wired; generic iOS Simulator build passes  
**Scope:** Health-domain instant actions only

## Action IDs and behavior

- `buildHealthyRoutine`: ordinary Health action; improves physical and mental wellbeing modestly and lowers body load.
- `trainHard`: ordinary Health action; state-contingent response. Lower current health or high body load reduces the physical gain and increases recovery load.
- `skipSleepForWork`: pressure-gated on employment and at least Medium Cash/Workload pressure; increases Health body load and lowers wellbeing.
- `mentalHealthDay`: appears at Medium Health/Body or Cash/Workload pressure; improves mental wellbeing and reduces body load, stabilizing an illness/burnout thread.
- `bingeDrink`: Health action gated to age 21+; raises Play, spends a small amount through Finance, lowers wellbeing, adds body load, and increases addiction pressure.

All five use `DomainActionRegistry`, `InstantActionCoordinator`, `ConditionHealthSystem`, existing simulator result/history/ledger recording, and the existing deterministic action/health random streams where applicable. No new model or save migration.

## Domain boundary

`ConditionHealthSystem` owns physical/mental wellbeing, body load, addiction pressure, and health-thread stabilization. Action requirements only read Career workload/employment and age. Generic action effects continue through the existing shared effect processor.

## Follow-up

Inspect the Health action list, requirements, previews, and outcome note copy at standard and accessibility text sizes. Automated tests were not run in this implementation turn.
