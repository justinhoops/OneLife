#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPORT="${1:-${TMPDIR:-/tmp}/onelife-seeded-playtest.json}"
export ONELIFE_PROBE_SOURCE="$ROOT/Scripts/SeededLifePlaytest.swift"
export ONELIFE_PROBE_BINARY="${ONELIFE_PLAYTEST_BINARY:-${TMPDIR:-/tmp}/onelife-seeded-playtest}"
mkdir -p "$(dirname "$REPORT")"
TEMP_REPORT="$(mktemp "${REPORT}.XXXXXX")"
trap 'rm -f "$TEMP_REPORT"' EXIT
status=0
bash "$ROOT/Scripts/run_core_probe.sh" > "$TEMP_REPORT" || status=$?
if python3 -m json.tool "$TEMP_REPORT" > /dev/null 2>&1; then
  mv "$TEMP_REPORT" "$REPORT"
  python3 - "$REPORT" <<'PY'
import json, sys
with open(sys.argv[1]) as source:
    r = json.load(source)
print(f"Seeded playtest: {r['completed']}/{r['lives']} lives completed; replay matched: {r['replayMatched']}")
print(f"Openings: {r['openings']}")
print(f"Follow-ups: {r['followUps']}")
print(f"Connected openings: {r['connectedOpenings']}")
print(f"Connected follow-ups: {r['connectedFollowUps']}")
print(f"Repeat occurrences: {r['repeatOccurrencesWithinLife']}")
print(f"Report: {sys.argv[1]}")
if r['seedCount'] >= 30:
    required = {'promotionCare', 'debtTrust', 'retirementIdentity'}
    missing = [arc for arc in sorted(required)
               if not r['openings'].get(arc) or not r['followUps'].get(arc)]
    if missing:
        print(f"Missing natural opening or follow-up coverage: {', '.join(missing)}", file=sys.stderr)
        sys.exit(1)
    connected = {'care-at-work', 'household-balance', 'health-and-work',
                 'property-budget', 'school-identity', 'retirement-connection'}
    missing = [arc for arc in sorted(connected)
               if not r['connectedOpenings'].get(arc) or not r['connectedFollowUps'].get(arc)]
    if missing:
        print(f"Missing connected story coverage: {', '.join(missing)}", file=sys.stderr)
        sys.exit(1)
PY
elif [[ "$status" -eq 0 ]]; then
  echo "Playtest produced an invalid report" >&2
  exit 1
fi
exit "$status"
