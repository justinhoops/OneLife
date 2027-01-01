# BitLife 3.29.0 static code review

## Scope

Local APK only. No installation, execution, network interaction by the app, or changes to OneLife game code. The filename labels the APK as modified. Its authenticity and the nature of modifications were not established.

- SHA-256 `23bc68055cf35b65ae2fbbb00ee4189793a7d61ac4185f48a24b55a97e8201ce`
- Package `com.candywriter.bitlife`, version 3.29.0, version code 1089
- Unity IL2CPP, ARM64 ELF `lib/arm64-v8a/libil2cpp.so`, metadata version 39
- Android minimum SDK 25, target SDK 36

## Architecture observed

The game logic is compiled from managed code into native ARM64 instructions. The APK contains metadata for names and member relationships, and Android DEX files for platform and SDK integration. Java decompilation alone cannot recover the C# game implementation.

| Component | Observed responsibilities |
|---|---|
| `Life` | Large life state and annual processing surface, including `IncrementAge`, `IncrementAgeSimulation`, and relative death checks |
| `Person` | Character attributes including age, health, happiness, intelligence, money, and relationship-related traits |
| `SimPerson` | Simulated person operations, including relationship checks and age-related updates |
| `ScenarioBase` | Scenario loading, presentation, choice handling, result application and currency impacts |
| `ScenarioController` | Scenario loading and delivery routing |
| `ScenarioCondition`, `ScenarioAction` | Condition evaluation and action execution |
| `LifeInterface` | UI refresh and interaction methods |
| `LifeLog` | Annual log increments, log entries and translation queue |
| `GameVars` | Settings and persistence-related methods |

These are observations from named metadata and selected native call sites. Class names alone do not establish runtime ownership or behavior.

## Annual tick

The native wrapper `Life.IncrementAge` calls `Life.IncrementAgeSimulation`, then `Life.IncrementAgeUI`, and finishes with a tail call through a field of the life object. The simulation body contains direct calls to world, asset, relationship and log operations. The table below is a selected set of direct call targets found in the disassembly. Branches and loops mean these calls do not necessarily run on every tick or in the order shown.

| Target | RVA | Static call sites |
|---|---|---|
| `LifeLog.IncrementAge` | `0x37838ec` | 1 |
| `SimPerson.IncrementYearsSinceDeath` | `0x2f492c4` | 14 |
| `SimPerson.IncrementYearsAsFriend` | `0x2f4bdf0` | 1 |
| `SimPet.IncrementAge` | `0x2e37244` | 1 |
| `SimPet.IncrementYearsSinceDeath` | `0x2e38bc0` | 1 |
| `SimPet.IncrementYearsSinceEscape` | `0x2e38bd0` | 1 |
| `SimPortfolio.IncrementAge` | `0x2d96cb8` | 1 |
| `SimInvestmentMarket.IncrementAge` | `0x2ddbf78` | 1 |
| `SimMarket.IncrementAge` | `0x2da7a28` | 1 |
| `SimCult.IncrementAge` | `0x2dbd108` | 1 |
| `SimHouse.IncrementAge` | `0x2e1fb2c` | 1 |
| `SimCar.IncrementAge` | `0x2e129f0` | 1 |
| `SimAircraft.IncrementAge` | `0x2e10258` | 1 |
| `SimWatercraft.IncrementAge` | `0x2e4cc70` | 1 |
| `SimRecreationalVehicle.IncrementAge` | `0x2df0c40` | 1 |
| `SimJewel.IncrementAge` | `0x2e223f4` | 1 |
| `SimHeirloom.IncrementAge` | `0x2e1e1fc` | 1 |
| `SimMusicInstrumentPhysical.IncrementAge` | `0x2e32d04` | 1 |
| `SimModelGift.IncrementAge` | `0x2f033a0` | 1 |
| `SimCasinoCollectible.IncrementAge` | `0x2dbae7c` | 1 |
| `SimRacingCollectible.IncrementAge` | `0x2dffecc` | 1 |
| `SimOutdoorFishingTreasure.IncrementAge` | `0x2dee504` | 1 |
| `SimRichSocialMedia.IncrementYears` | `0x2f866ac` | 1 |
| `SimMusicProfession.IncrementAge` | `0x2f9057c` | 1 |
| `Life.CheckForRelativeDeaths` | `0x3673aa4` | 1 |
| `SimLandlordPortfolio.IncrementAge` | `0x2de48dc` | 1 |
| `SimAuctionItem.IncrementAge` | `0x2d9bcb8` | 1 |
| `SimSpyAgency.IncrementAge` | `0x2e073f0` | 1 |
| `SimZoo.IncrementAge` | `0x2e921f0` | 1 |
| `SimCasino.IncrementAge` | `0x2db14f4` | 1 |
| `SimLuxury.IncrementAge` | `0x2de84a0` | 1 |
| `SimRacing.IncrementAge` | `0x2df83d0` | 1 |
| `SimOutdoor.IncrementAge` | `0x2defabc` | 1 |
| `SimSeniorCenter.IncrementAge` | `0x2e0d4bc` | 1 |
| `SimFightClub.IncrementAge` | `0x2dc5f0c` | 1 |
| `GenesisEntityContainer.IncrementAge` | `0x3348924` | 1 |
| `GenesisEntityContainer.GetAndClearPendingDeathScenarios` | `0x334a7c8` | 1 |
| `GenesisController.LoadResourceAsQueuedScenario` | `0x337a698` | 1 |
| `SimBankLoan.IncrementAge` | `0x2d9b74c` | 1 |
| `SimWorld.IncrementAgeAndSuppressLog` | `0x2d5a9a4` | 1 |
| `AchievementManager.AnnualCheckForAchievements` | `0x26760c4` | 1 |

## Selected method references

### Life

| Method | Native RVA |
|---|---|
| `YearsSinceScenario` | `0x3669a10` |
| `IncrementAge` | `0x366eb30` |
| `IncrementAgeSimulation` | `0x366eb54` |
| `IncrementAgeUI` | `0x3673410` |
| `CheckForRelativeDeaths` | `0x3673aa4` |
| `CheckForRelativeDeathsFather` | `0x36767bc` |
| `CheckForRelativeDeathsMother` | `0x367690c` |
| `CheckForRelativeDeathsLover` | `0x3676a5c` |
| `CheckForRelativeDeathsChildren` | `0x3676d18` |
| `CheckForRelativeDeathsSiblings` | `0x3677124` |
| `CheckForRelativeDeathsGrandchildren` | `0x3677408` |
| `CheckForRelativeDeathsNiecesAndNephews` | `0x3677810` |
| `CheckForRelativeDeathsStepfather` | `0x3677c0c` |
| `CheckForRelativeDeathsStepmother` | `0x3677d24` |
| `CheckForRelativeDeathsPets` | `0x3677e3c` |
| `CheckForRelativeDeathsFriends` | `0x3678208` |
| `CheckForRelativeDeathsAgent` | `0x3678608` |
| `CheckForRelativeDeathsFamiliar` | `0x367870c` |
| `ImpactNuclearFamilyRelationship` | `0x3678cd0` |
| `ImpactAllRelationshipStrengthsForCult` | `0x367d1a8` |
| `ImpactAllRelationshipStrengths` | `0x367ddbc` |
| `ImpactAllRelationshipsForParentsAndSiblingsAndLoverAndChildrenAndGrandchildrenAndNiecesNephews` | `0x367e760` |

### Scenario processing

| Method | Native RVA |
|---|---|
| `PublishCsvDataDuringLoad` | `0x33a0410` |
| `SplitBluePrintChain` | `0x33a0510` |
| `ChainContainsAbortOnFailureBlueprint` | `0x33a0764` |
| `LoadAndShowScenario` | `0x33a0a4c` |
| `CreateEventDeliveryController` | `0x33a1968` |
| `CreateResourceRoutingController` | `0x33a1a5c` |
| `LoadScenario` | `0x33a17bc` |
| `GetScenarioIdForFilter` | `0x33a1b68` |

| Method | Native RVA |
|---|---|
| `IsSelected` | `0x33a2b2c` |
| `CreateRuntimeBluePrintData` | `0x33a32b8` |
| `ProcessCondition` | `0x33a33a8` |
| `SetDefines` | `0x33a36b4` |
| `SetVariables` | `0x33a3838` |
| `SetMethods` | `0x33a39bc` |

| Method | Native RVA |
|---|---|
| `Run` | `0x33a3ba8` |
| `RunCore` | `0x33a3cb4` |
| `RunAdvancedLogic` | `0x33a40d8` |
| `TrySetupRoute` | `0x33a4b38` |
| `CommitOncePerCardRoute` | `0x33a4c18` |
| `SetupCondition` | `0x33a4230` |

## Implications for OneLife

The annual wrapper demonstrates a simulation/UI boundary, while the large `Life` class also directly calls many domain-specific operations. For OneLife, the useful design lesson is to retain the annual sequencing and separate presentation, while keeping domain state and calculations in specialized systems. A scenario condition/action layer and a separate log are useful patterns to evaluate independently.

## Method and limits

The manifest was decoded with apktool. A static [IL2CPP metadata reader](https://github.com/Qaisar004/Reverse-Engineering-) decoded metadata and linked method slots to native addresses. Xcode LLVM objdump disassembled the annual wrapper and simulation body. No runtime behavior was tested. Native RVAs are specific to this binary and are not source line numbers. The analysis did not reconstruct original C# source, establish exact formulas or balance values, or verify the modification history. Third-party SDK names in the package do not prove that each SDK is active.
