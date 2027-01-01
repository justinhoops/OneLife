# Start Life — larger and blended households

This extends Phase 3 before portrait/genetics work. Every newly generated life has a shared sibling-count roll covering 0–6 total full, half and step siblings:

| Siblings | Weight |
|---:|---:|
| 0 | 22% |
| 1 | 33% |
| 2 | 23% |
| 3 | 13% |
| 4 | 6% |
| 5 | 2% |
| 6 | 1% |

These are authored gameplay weights. The household type roll is independent: two parents 47%, one parent 25%, blended family 18%, relative guardian 10%. Blended families have a resident parent and stepparent, with a possible nonresident biological parent. Each sibling slot in blended families can be a step (35%) or half sibling (20%); single-parent households may have half siblings (15%). A step sibling can live elsewhere, and shares the stepparent's generated surname. Sibling ages are bounded by a plausible adult age, and sibling count remains stable when changing the household type. Identical ages do not automatically imply twins.

The contact cap expands to nine (three adult contacts and six siblings); the player's own children are still separate, capped at six, and remain empty at creation. The existing People and Family systems display the precise relationship titles and apply the existing bond and appraisal rules. Opening ages and residence are historical, not a dynamic custody or stepfamily lifecycle.

Save v69 keeps older household rosters unchanged; it never adds siblings retroactively. Future partners bringing their own children, custody schedules, and biological/adoptive lineage for genetics are separate work.

## Verification
A host probe tested 1,000 seeded household pairs. Observed sibling counts 0–6 respectively: 214, 327, 227, 137, 63, 23, 9. Blended fixtures produced 562 stepsiblings and 311 half siblings; independent sibling counts, unique contact IDs, nine-contact normalization, age-up, save round trip and version-68 migration all passed.
Four focused iOS simulator tests passed, including selecting a blended household and finding the stepparent in People. Full regression suite and physical-device performance were not run.
Release host performance gate passed all three runs (median annual tick p95: 0.382 ms). This is the standard host baseline gate, not a physical-device trace or a dedicated nine-contact benchmark.
