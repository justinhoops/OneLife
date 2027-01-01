# Sprint 9 — Playability and UI polish

## Changes

- Compact the dashboard profile while keeping its portrait, identity and existing Dossier styling.
- Bring the Life feed into view after a history update. Keep the latest chapter first.
- Place suggested actions immediately after the domain overview on full pages.
- Show committed stat changes with animated icons, direction arrows and brief color pulses. Show current balances and stat values normally, without displaying numeric change amounts.
- Use directional wording for action estimates and accessibility announcements. Historical stat indicators remain still.
- Respect Reduce Motion and retain the skippable yearly sequence.

## Verification

The final simulator run passed 477 unit tests across 33 suites and seven focused UI tests. Coverage included feedback direction, committed cash balances, navigation, enlarged text, yearly transitions and event decisions. The feature audit passed all 18 checks.

![Compact dashboard](../../../artifacts/Sprint9/dashboard.png)

## Remaining checks

Physical-device sessions should assess the feel of the pulses and haptics, readability in bright light, and how quickly players can reach actions and read the latest year.
