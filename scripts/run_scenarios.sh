#!/bin/sh
set -e
ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/data/runs"
mkdir -p "$OUT"
sh "$ROOT/scripts/run_phase.sh" >/dev/null
sh "$ROOT/scripts/run_ped.sh" >/dev/null
sh "$ROOT/scripts/run_actuated.sh" >/dev/null
sh "$ROOT/scripts/run_preempt.sh" >/dev/null
sh "$ROOT/scripts/run_conflict.sh" >/dev/null
sh "$ROOT/scripts/run_dual.sh" >/dev/null
count=$(ls -1 "$ROOT/data/scenarios"/*.scn | wc -l | tr -d ' ')
echo "SCENARIOS_PASS|共${count}套车流与抢占工况全部对拍吻合" > "$OUT/scenarios.log"
