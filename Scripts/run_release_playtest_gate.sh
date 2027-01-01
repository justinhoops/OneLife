#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
export ONELIFE_PROBE_SOURCE="$ROOT/Scripts/ReleasePlaytestGate.swift"
export ONELIFE_PROBE_BINARY="${TMPDIR:-/tmp}/onelife-release-playtest-gate"
export ONELIFE_SWIFT_OPTIMIZATION=-O
bash "$ROOT/Scripts/run_core_probe.sh"
