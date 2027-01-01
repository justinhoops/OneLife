#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
python3 Scripts/inventory_features.py --check
if [[ "${1:-}" == "--inventory-only" ]]; then
  exit 0
fi
export ONELIFE_PROBE_SOURCE="$ROOT/Scripts/FeatureIntegrationAudit.swift"
export ONELIFE_PROBE_BINARY="${TMPDIR:-/tmp}/onelife-feature-integration-audit"
export ONELIFE_SWIFT_OPTIMIZATION="-Onone"
bash Scripts/run_core_probe.sh
