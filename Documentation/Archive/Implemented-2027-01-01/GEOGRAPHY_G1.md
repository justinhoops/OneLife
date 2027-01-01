# G1 — Birthplace and residence

New lives use 30 places across 19 states and Washington, DC. The catalog includes the original 25 proposed cities plus Odessa, Marfa, Beckley, Decorah and Elko. Settlement categories, regional conditions and selection weights are game design choices. Industry descriptions are for the picker and profile. They do not confer hiring bonuses.

## How a life starts

- Random and Automatic use the same weighted draw from a dedicated birthplace stream. The order of the catalog and its weights affect new seeds. Preserve raw city IDs across releases.
- Custom supports city, state name and postal code search. Selecting a city stages the school and market preview. Apply commits the draft. Cancel discards it.
- Each scenario chooses from a small compatible group using its own seed stream. Authored school and household settings take precedence. All locations remain available in Custom regardless of household or background.
- The world profile supplies existing cost, hiring, layoff and unemployment support modifiers. Education still owns school weights. No additional regional multipliers or yearly work are needed for G1.

## Save contract

Version 72 stores separate city IDs for immutable birthplace and current residence. They start equal. A residence change replaces the local profile while preserving origin, economic cycles, school history and random streams. This is a model operation only. Player relocation, its costs and social consequences belong to G4.

When residence is absent, decoding uses the stored birthplace. Unlocated lives stay unlocated. The six earlier fictional places remain valid for saved games and are excluded from the picker and generation. Loading keeps the saved profile. Never remap a fictional origin to a real city.

## Follow-up

G2 covers regional earnings, housing and taxation. G3 connects industries to job availability. G4 enables moving. G5 links political issues and elections to jurisdiction. G6 covers regional events, balancing and broader playtests.

## Verification

The iOS simulator passed 17 focused model tests and three UI journeys covering Random, Custom and Scenarios. Tests include all 30 catalog entries, independent generation, v71 migration for all six original towns, an older unlocated save, distinct origins and residences after a round trip, and Cancel, Apply and relaunch for Los Angeles. The debug core probe also completed. Full regression and Release performance testing remain outstanding.
