#!/bin/sh
set -e
ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
sh "$ROOT/scripts/run_phase.sh"
sh "$ROOT/scripts/run_ped.sh"
sh "$ROOT/scripts/run_actuated.sh"
sh "$ROOT/scripts/run_preempt.sh"
sh "$ROOT/scripts/run_conflict.sh"
sh "$ROOT/scripts/run_dual.sh"
sh "$ROOT/scripts/run_synth.sh"
sh "$ROOT/scripts/run_scenarios.sh"
sh "$ROOT/scripts/check_profiles.sh"
echo "ALL_VERIFY_PASS|全部仿真对拍与门级零锁存核查通过"
