# Phase 4 — Performance evidence

## Implemented

- Added Points of Interest intervals for event selection, cast resolution, finance settlement, asset preparation and settlement, state normalization and persistence enqueue. Existing yearly and save intervals remain in place.
- Cached immutable event ID and headline sets. Recent-event lookup now uses the same registered IDs through a set, preserving selection order and random draws.
- Extended the optimized host probe with populated asset and cast fixtures, 100- and 500-person cast scaling, recovery and terminal ticks, real local save/load, and long-life JSON size and process peak RSS checkpoints.
- Verified that 152 persistence requests coalesce to two saves while the first write is held, with the latest snapshot preserved.
- Added [the performance gate](../../Scripts/run_performance_gate.sh). It runs three Release host passes by default and gates the median of their p95 values. A single-run baseline showed noise in cast timing, so the repeated-run comparison uses the same workload and run count.

## Run

```sh
bash Scripts/run_performance_gate.sh
bash Scripts/run_performance_gate.sh --baseline Documentation/Working/PerformanceHostBaseline.json
```

Use `--write-baseline PATH` to record a new baseline after reviewing changes. Use the same host and run count for comparisons. `ONELIFE_PERF_LOG` preserves individual run logs. The first build can take several minutes.

## Host results

macOS 26.4.1, Mac17,3, arm64. The [baseline](PerformanceHostBaseline.json) records the checkout commit and three runs. The working tree contained uncommitted phase changes. Values below are median p95 across those runs.

| Path | p95 |
| --- | ---: |
| Instant action | 0.203 ms |
| Yearly tick | 0.331 ms |
| Ordinary event tick | 0.315 ms |
| Health recovery tick | 0.123 ms |
| Maximum-age terminal tick | 0.144 ms |
| Event selection | 0.203 ms |
| Cast resolution, 100 / 500 people | 0.182 / 0.944 ms |
| Finance settlement | 0.003 ms |
| Asset preparation / settlement | 0.0015 / 0.0016 ms |
| State normalization | 0.0016 ms |
| Persistence enqueue | 0.0125 ms |
| Local JSON save / load | 2.18 / 1.54 ms |

Each run measured 11,500 actions, 250 general yearly ticks and 150 samples per targeted path after warm-up. The long-life checkpoints reached ages 28, 48 and 67 with JSON sizes of 36,385, 56,218 and 58,729 bytes. Process peak RSS was approximately 21–22 MB across checkpoints. This is a process high-water mark, including the benchmark workload.

The iOS unit suite ran 438 tests with the same eight existing issues. The host budget gate and repeated baseline comparison passed.

## Remaining release evidence

The paired iPhone reports unavailable developer-image services and an offline Instruments connection. Physical-device Release traces and UI responsiveness remain unverified. Collect the yearly and instant Points of Interest traces on a supported connected device before release sign-off.

The ordinary fixture produced event ticks. A separate quiet-tick sample was not observed in this run. The host benchmark does not establish device performance or prove absence of memory leaks.
