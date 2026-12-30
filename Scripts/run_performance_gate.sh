#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
LOG="${ONELIFE_PERF_LOG:-$(mktemp -t onelife-performance)}"
RUNS="${ONELIFE_PERF_RUNS:-3}"
if (( RUNS < 1 )); then echo "ONELIFE_PERF_RUNS must be positive" >&2; exit 2; fi
logs=()
cleanup() {
  if [[ -z "${ONELIFE_PERF_LOG:-}" ]]; then
    python3 - "$LOG" "${logs[@]}" <<'PY'
import sys
from pathlib import Path
for path in sys.argv[1:]:
    Path(path).unlink(missing_ok=True)
PY
  fi
}
trap cleanup EXIT
for ((run=1; run<=RUNS; run++)); do
  path="$LOG.run$run"
  logs+=("$path")
  ONELIFE_SWIFT_OPTIMIZATION=-O ONELIFE_PERF_ACTION_SAMPLES=100 ONELIFE_PERF_YEAR_SAMPLES=250 \
    bash Scripts/run_core_probe.sh --performance-only | tee "$path"
done
python3 Scripts/check_performance.py "${logs[@]}" "$@"
