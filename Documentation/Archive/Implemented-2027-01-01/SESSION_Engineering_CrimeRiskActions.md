# Session Engineering — Crime/Risk Actions

**Status:** Complete
**Date:** October 19, 2026

## Action IDs and routing

Five existing `CrimeOperationType` cases were added and flow through `CrimeSystem.executeSolo`, the existing crime console, legal registration, reaction coordination, `LifeSimulator.record`, and playtest recording:

- `mischief` → `crime.operation.mischief`
- `pickpocket` → `crime.operation.pickpocket`
- `porchPiracy` → `crime.operation.porchPiracy`
- `moneyLaundering` → `crime.operation.moneyLaundering`
- `bribingOfficial` → `crime.operation.bribingOfficial`

Petty operations are solo starter actions at 14. Money laundering and bribery use the same solo path from 18. Organization authority gates for prior operations remain unchanged.

## Resolution notes

Operation definitions provide distinct heat, failure health/cost, and payout behavior. Bribery spends cash on both success and failure; laundering has lower success cost and a higher failure fee. Successful financial-crime operations can reduce an existing open file's trace/visibility, while the criminal-path outcome still carries risk. No extra model or fame layer was introduced.

After police detection, a formal case or petty conviction triggers the existing family consequence. Without a formal record, a family discovery roll uses `legalRandom` and `clamp(5, 60, risk/4 + heat/4 + notoriety/8 + strongestFamilyContactBond/25)`. The roll is omitted when there are no family contacts. Either path invokes the family reaction once.

## Persistence and playtest

`HistoryEntry.actionKey` is optional and backward-compatible. Every solo, plan, and delegated operation records the stable crime key, while `PlaytestSource.crimeOperation` sets kind `instantAction` and domain `crime`.

## Verification

Focused CrimePathTests: 48/48 pass. Full OneLifeTests target: 336/349 pass; 13 failures are outside `CriminalPathTests` (replay, age-up, action-registry, and asset/migration expectations). The UI test bundle and manual Crime console inspection were not run to completion.
