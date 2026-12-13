#!/bin/sh
set -e
ROOT="$(CDPATH= cd -- "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/data/runs"
mkdir -p "$OUT"
cd "$ROOT"
iverilog -g2005 -I rtl -o "$OUT/tb_emergency_preempt.vvp" rtl/tick_prescaler.v rtl/input_latch_unit.v rtl/phase_ring_fsm.v rtl/actuated_extender.v rtl/ped_walk_ctrl.v rtl/preempt_arbiter.v rtl/conflict_monitor.v rtl/night_degrade_ctrl.v rtl/countdown_decoder.v rtl/lamp_output_mux.v rtl/cycle_telemetry.v rtl/crosssig_core.v rtl/dual_junction_top.v tb/tb_emergency_preempt.v
vvp "$OUT/tb_emergency_preempt.vvp" | tee "$OUT/preempt.log"
grep -q "RESULT|PASS" "$OUT/preempt.log"
