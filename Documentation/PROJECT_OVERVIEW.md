# Project overview

OneLife is a local single-player life simulation for iOS and iPadOS. Start a life, make bounded decisions, advance a year, respond to consequential events, and reach a terminal Life Review. The intended experience is a 30–45 minute life with multiple viable paths. Human duration still needs release evidence.

## Loop

1. Choose Random, Custom or a scenario. Preview a seeded identity, household and location.
2. Inspect vitals, pressures and available actions. School commitments, work, relationships, money and activities share the life state.
3. Commit an instant action for immediate feedback or tap Age Up to settle the next year. Resolve pending choices before advancing again.
4. Navigate changing circumstances and recovery windows. A terminal condition opens Life Review and New Life.

## Stack and maturity

- Swift and SwiftUI in [OneLife](../OneLife), with the [Xcode project](../OneLife.xcodeproj/project.pbxproj).
- Codable local JSON saves and seeded simulation. No backend is required.
- XCTest targets in [unit tests](../OneLifeTests) and [UI tests](../OneLifeUITests). Native host probes and shell gates live in [Scripts](../Scripts).
- Core systems and substantial optional career, legal, social and activity content exist. Integration and runtime proof vary by feature. See [current state](CURRENT_STATE.md).

The baseline and working-tree caveat live in [current state](CURRENT_STATE.md). Start engineering navigation with [architecture](Architecture.md).
