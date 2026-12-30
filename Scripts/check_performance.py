#!/usr/bin/env python3
"""Validate host benchmarks using the median p95 across repeated runs."""
import argparse
import json
import platform
import re
import statistics
import subprocess
from pathlib import Path

BUDGET_NS = {
    "action": 8_000_000,
    "year": 16_700_000,
    "persistence_enqueue": 1_000_000,
    "local_json_save": 50_000_000,
    "local_json_load": 50_000_000,
}
REQUIRED = set(BUDGET_NS) | {
    "event_selection", "cast_resolution", "finance_settlement",
    "asset_preparation", "asset_settlement", "state_normalization",
    "cast_100", "cast_500", "year_health_recovery_recovery", "year_maximum_age_terminal",
}


def read_metrics(path):
    metrics = {}
    for line in path.read_text().splitlines():
        match = re.search(r"CORE_PROBE (action|year)_ns samples=(\d+) .*?p95=(\d+)", line)
        if match:
            name, samples, p95 = match.groups()
            metrics[name] = {"samples": int(samples), "p95_ns": int(p95)}
        match = re.search(r"HOT_PATH name=(\S+) samples=(\d+) .*?p95_ns=(\d+)", line)
        if match:
            name, samples, p95 = match.groups()
            metrics[name] = {"samples": int(samples), "p95_ns": int(p95)}
    return metrics


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("logs", type=Path, nargs="+")
    parser.add_argument("--baseline", type=Path)
    parser.add_argument("--write-baseline", type=Path)
    args = parser.parse_args()
    runs = [read_metrics(path) for path in args.logs]
    errors = []
    for index, run in enumerate(runs, 1):
        for name in sorted(REQUIRED):
            if name not in run or run[name]["samples"] < 100:
                errors.append(f"run {index}: {name} missing or below 100 samples")

    common = set.intersection(*(set(run) for run in runs))
    metrics = {
        name: {
            "samples": min(run[name]["samples"] for run in runs),
            "p95_ns": int(statistics.median(run[name]["p95_ns"] for run in runs)),
        }
        for name in common
    }
    for name, metric in sorted(metrics.items()):
        limit = BUDGET_NS.get(name)
        if name.startswith("year_") and metric["samples"] >= 100:
            limit = 16_700_000 if name.endswith("_quiet") else 33_000_000
        if limit and metric["p95_ns"] > limit:
            errors.append(f"{name}: p95 {metric['p95_ns']} ns exceeds {limit} ns")
        print(f"{name}: median_p95={metric['p95_ns']} ns samples_per_run={metric['samples']}")

    if args.baseline:
        baseline = json.loads(args.baseline.read_text())
        if baseline.get("host") != platform.platform() or baseline.get("runs") != len(runs):
            errors.append("baseline host or run count differs from this measurement")
        for name, metric in metrics.items():
            previous = baseline["metrics"].get(name, {}).get("p95_ns")
            if previous and metric["p95_ns"] > max(previous * 1.20, previous + 5_000):
                errors.append(f"{name}: p95 regressed from {previous} to {metric['p95_ns']} ns")

    if errors:
        for error in errors:
            print(f"FAIL {error}")
        raise SystemExit(1)
    if args.write_baseline:
        try:
            commit = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
        except subprocess.CalledProcessError:
            commit = "unknown"
        args.write_baseline.write_text(json.dumps({
            "host": platform.platform(), "commit": commit, "runs": len(runs), "metrics": metrics
        }, indent=2, sort_keys=True) + "\n")
    print(f"PASS host performance gate runs={len(runs)}")


if __name__ == "__main__":
    main()
