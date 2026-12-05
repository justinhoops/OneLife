# QA — Instant Actions Dynamic Slice 1

**Status:** Partial — 5 focused simulator tests pass with zero failures. Manual grid/pressure-sheet inspection and a short seeded-life check remain open.

| Area | Setup | Expected |
|---|---|---|
| Workload pressure | workload/burnout below 45, then 45, then 65 | Workload pressure reads Low, Medium, High; actions appear/disappear at their configured thresholds. |
| Protect sleep | Health/body Medium+ | Action appears only while triggered and improves health/play. |
| Delegate | Employed, workload High | Workload/burnout decrease; performance trade-off is recorded. |
| Sick day | Employed, paid leave ≥1, workload Medium+ | One paid day is consumed; health/workload/burnout improve. Zero leave or no job prevents execution. |
| Payment | Debt and burn High | Finance relief path applies once; fee and reduced stress are recorded. No debt or cleared pressure prevents appearance/execution. |
| Condition actions | Active condition and body pressure Medium+ | Manage Flare appears and resolves through ConditionHealthSystem. |
| Recovery choices | Health/body High or workload High | Both choices appear; Fight Back improves recovery, Push Through trades health for progress. |
| Partner focus | Reserved partner with resentment ≥35; supportive partner under load | Correct partner-specific suggestion appears; changing focus suppresses it. |
| Jealous NPC | Cast member with active jealous circumstance | Address Jealousy appears only for that cast member and clears the circumstance on execution. |
| Family contact | Caregiving load ≥8, contact bond ≥40 | Ask Family appears for that contact; stale targets are rejected. |
| Adult child | Non-dependent child finding footing or needs support | Call Without Advice appears; Send Money appears only for needs-support and $500 available. |
| Outcomes | Execute every action with fixed state/seed | Deterministic state/outcome; immediate record and ledger pulse; expected domain state changes. |
| UI | Open Love/Cash/Health grids, focus picker, pressure sheets, previews | Grid stays two columns; focused actions appear in Suggested; related pressure action leads pressure detail; compact/late-game remains usable. |
