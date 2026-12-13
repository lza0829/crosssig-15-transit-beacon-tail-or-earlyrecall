#!/bin/sh
set -e
ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/data/runs"
mkdir -p "$OUT"
cd "$ROOT"
yosys -Q -p "
  read_verilog -I rtl rtl/tick_prescaler.v rtl/input_latch_unit.v rtl/phase_ring_fsm.v rtl/actuated_extender.v rtl/ped_walk_ctrl.v rtl/preempt_arbiter.v rtl/conflict_monitor.v rtl/night_degrade_ctrl.v rtl/countdown_decoder.v rtl/lamp_output_mux.v rtl/cycle_telemetry.v rtl/crosssig_core.v rtl/dual_junction_top.v
  hierarchy -check -top dual_junction_top
  proc; opt; fsm; opt; memory; opt
  check -assert
  stat
" 2>&1 | tee "$OUT/synth.log"

if grep -E '\$_DLATCH|\$dlatch' "$OUT/synth.log" >/dev/null 2>&1; then
  echo "SYNTH_FAIL|检测到意外锁存器" | tee -a "$OUT/synth.log"
  exit 1
fi
if grep -Ei "inferred latch|latches were inferred|combinational loop" "$OUT/synth.log" >/dev/null 2>&1; then
  echo "SYNTH_FAIL|检测到锁存器或组合环路违例" | tee -a "$OUT/synth.log"
  exit 1
fi
echo "SYNTH_PASS|零锁存器且零组合环路核查通过" | tee -a "$OUT/synth.log"
