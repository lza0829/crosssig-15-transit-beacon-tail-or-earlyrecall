"""门级查锁报告结构化解析器（提取触发器、逻辑门与锁存器数量，零原始日志外露）。"""

from __future__ import annotations

import re

MODULE_CN_MAP = {
    "dual_junction_top": "双路口并排顶层控制器",
    "crosssig_core": "单路口信号控制核心",
    "tick_prescaler": "秒拍与闪烁分频器",
    "input_latch_unit": "过街与地感输入锁存单元",
    "phase_ring_fsm": "四相位主环轮转器",
    "actuated_extender": "地感压车续秒控制器",
    "ped_walk_ctrl": "斑马线过街与频闪控制器",
    "preempt_arbiter": "特种车辆抢占仲裁器",
    "conflict_monitor": "独立硬件绿冲突监视器",
    "night_degrade_ctrl": "夜间黄闪降级控制器",
    "countdown_decoder": "双位数倒计灯牌译码器",
    "lamp_output_mux": "四层灯色安全选通驱动器",
    "cycle_telemetry": "周期与放行统计计数器",
}


def parse_synth_summary(log_text: str) -> dict[str, object]:
    passed = "SYNTH_PASS" in log_text
    latch_cnt = 0
    dff_cnt = 0
    logic_cells = 0
    wires_cnt = 0
    cur_mod = ""
    mod_stats: dict[str, dict[str, int]] = {}

    for raw in log_text.splitlines():
        line = raw.strip()
        m_head = re.match(r"^===\s+([A-Za-z0-9_]+)\s+===$", line)
        if m_head:
            cur_mod = m_head.group(1)
            mod_stats.setdefault(cur_mod, {"cells": 0, "dff": 0, "latch": 0})
            continue
        m_wires = re.match(r"^Number of wires:\s+(\d+)", line)
        if m_wires and cur_mod == "dual_junction_top":
            wires_cnt = int(m_wires.group(1))
            continue
        m_cells = re.match(r"^Number of cells:\s+(\d+)", line)
        if m_cells and cur_mod:
            val = int(m_cells.group(1))
            mod_stats.setdefault(cur_mod, {"cells": 0, "dff": 0, "latch": 0})["cells"] = val
            continue
        m_cell_item = re.match(r"^(\$[A-Za-z0-9_]+)\s+(\d+)$", line)
        if m_cell_item and cur_mod:
            cname, cnum_s = m_cell_item.group(1), m_cell_item.group(2)
            cnum = int(cnum_s)
            upper = cname.upper()
            if "DLATCH" in upper or "LATCH" in upper:
                latch_cnt += cnum
                mod_stats[cur_mod]["latch"] += cnum
            elif "DFF" in upper:
                dff_cnt += cnum
                mod_stats[cur_mod]["dff"] += cnum
            else:
                logic_cells += cnum

    rows: list[list[str]] = []
    for eng_name, cn_name in MODULE_CN_MAP.items():
        st = mod_stats.get(eng_name, {"cells": 0, "dff": 0, "latch": 0})
        if st["cells"] == 0 and eng_name != "dual_junction_top":
            continue
        verdict = "零锁存合格" if st["latch"] == 0 else "检出锁存违例"
        rows.append(
            [
                cn_name,
                f"{st['cells']} 个",
                f"{st['dff']} 个",
                f"{st['latch']} 个",
                verdict,
            ]
        )

    return {
        "passed": passed and latch_cnt == 0,
        "latch_cnt": latch_cnt,
        "dff_cnt": dff_cnt,
        "logic_cells": logic_cells,
        "wires_cnt": wires_cnt,
        "rows": rows,
    }
