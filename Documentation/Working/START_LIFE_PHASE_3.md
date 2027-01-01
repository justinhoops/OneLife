# Start Life — Phase 3: Identity and household

## Scope

New lives generated through `LifeGenerationSystem` now have a given name,
surname, gender, and a starting household. Character display names combine
the given name and surname; old names remain unmodified. Custom creation can
override the surname, gender, and household structure; leaving an override
unset uses a deterministic seed-generated value.

The original catalog contains 40 given names and 32 surnames. Household
structures are two parents, one resident parent (a nonresident parent may
also be present), or a relative guardian. The sibling roll is independent of
household structure and generates zero to three siblings. All starting
contacts share the family surname in this phase. No gender or household
structure directly modifies stats, career capabilities, or starting cash.

## Ownership and continuity

- Character identity owns its data; `CharacterIdentitySystem` owns generation.
- `FamilySystem` generates the initial household using independent seed lanes
  and returns a `FamilyState`. Contacts use existing family bond, reaction,
  judgement and contextual action mechanics. Their stable origin keys do not
  depend on the display name.
- Opening age and household residence are historical details, not current age
  or current residence. Existing saves are not assigned invented relatives.
- The start preview, opening chapter, People focus options and Family detail
  read the canonical state. The custom editor previews the exact staged state.
- Save version 67 uses optional identity/household fields. Version-66 saves
  keep their names, contacts and random streams.

## Follow-up

Current family contacts use the existing relationship lifecycle. Phase 3
does not introduce parent/sibling mortality, a live residence model, family
genetics, or geographic/cultural name selection. Those require separate
domain-owned lifecycle and appearance work; the historical opening roster
must not be mistaken for current household membership.

## Evidence

A host regression probe checked 200 random lives (183 unique full names,
all three household structures), deterministic generation, valid contact
IDs and resident adult counts, independent gameplay random streams, reactions,
save round trips, and version-66 migration. All passed. Focused iOS unit
and UI tests cover the same invariants and the custom-to-People journey.

The iOS build succeeded, and the custom surname/gender/guardian-to-People
UI test passed on the simulator. The standard host performance gate passed
three Release runs; median yearly p95 was 213,083 ns (~0.213 ms). This is
the standard host benchmark, not a physical-device UI trace.
