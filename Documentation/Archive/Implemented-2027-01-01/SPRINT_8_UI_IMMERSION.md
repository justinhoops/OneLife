# Sprint 8 — UI and immersion

## Changes

- The Life Dossier attention card preserves priority order and shows up to three distinct domains. Urgent health and ordinary health warnings share one slot. General skill suggestions stay in the domain pages. Rows open the existing action preview or domain review.
- Domain pages begin with a compact, state-based overview. School, college, education recovery, career and retirement use their own relevant measures.
- Decision moments lead with the headline. Available choices show up to three possible stat changes when those ranges are defined. Locked choices retain their reason.
- At accessibility text sizes in portrait, the vitality bar stacks its three controls with scalable text. Compact landscape retains the horizontal fallback to leave room for navigation and Age Up.
- The dashboard profile now opens with a clear identity label.

## Verification

The final iOS simulator run passed 476 unit tests across 33 suites and three focused UI tests. A separate focused run passed six UI tests covering navigation, large text, domain details and two event flows. The feature audit passed all 18 checks. The final screenshot shows the late-life dashboard with two current priorities.

![Late-life dashboard](../../../artifacts/Sprint8/late-life-dashboard.png)

## Remaining release checks

Use a physical iPhone to assess the two-second glance target, VoiceOver focus order, large text, contrast, haptics and one-handed reach. A simulator run cannot establish these human timing or tactile results.
