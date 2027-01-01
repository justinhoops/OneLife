# Testing

## Commands

Run from the repository root on macOS with Xcode selected.

- List schemes and destinations with xcodebuild -list -project OneLife.xcodeproj and xcrun simctl list devices. Run xcodebuild test -project OneLife.xcodeproj -scheme OneLife -destination 'platform=iOS Simulator,name=<installed device>' with a valid destination.
- bash Scripts/run_core_probe.sh compiles an optimized native host probe against production sources. It checks complete lives, replay, strategy divergence and timing.
- bash Scripts/run_feature_audit.sh checks inventory and selected executable integration fixtures. Use --inventory-only for the static check.
- bash Scripts/run_seeded_playtest.sh /tmp/onelife-seeded-playtest.json checks natural story exposure and replay.
- ONELIFE_RELEASE_REPORT=/tmp/onelife-save-replay.json bash Scripts/run_release_playtest_gate.sh checks disk round trips and continued replay.
- bash Scripts/run_performance_gate.sh runs repeated optimized host measurements. Use an idle host and compare against [baseline](Working/PerformanceHostBaseline.json).

## Evidence

Historical results belong to their recorded snapshots. [QA](QA.md), [feature audit](Working/FEATURE_INTEGRATION_AUDIT.md) and [save replay](Working/PHASE_6_SAVE_REPLAY.md) document prior runs. The integration audit recorded 431 tests with eight issues and three failing politics boundary smoke checks. The later save replay note reports 447 passing unit tests and 45 successful disk continuations. These are different snapshots and do not establish current results.

See [performance budgets](Working/CORE_PERFORMANCE_BUDGETS.md) and [host performance](Working/PHASE_4_PERFORMANCE.md). Host p95 values cannot certify device responsiveness. Compare workload size when interpreting load time regressions.

## Current handoff run

The full core probe failed its personality cadence guard. The feature audit stopped on a stale inventory. The three-run host performance gate passed. See [validation](HANDOFF_VALIDATION.md) for exact scope and metrics.

## Regression priorities

- Assert state transitions and costs, including rejection and stale targets, through the actual player request route.
- Check yearly ordering, activation, capped consequences, RNG stream independence and deterministic replay.
- Round-trip midyear saves, pending events, activity windows and legacy migrations. Reject future or corrupt saves safely.
- Exercise UI navigation, large text, VoiceOver, Reduce Motion, lifecycle relaunch and physical-device performance.
- Check natural discovery alongside forced branch fixtures. Ten reviewed human lives and timing remain separate evidence gates.

See [current state](CURRENT_STATE.md) for baseline scope. Handoff run results are recorded in [validation](HANDOFF_VALIDATION.md).
