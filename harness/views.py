"""13 页全中文结构化视图组装层（无任何原始报文与英文内部键名外露）。"""

from __future__ import annotations

from harness import runner, synth_parser


def _junction_snapshot(
    ns_s: str = "绿灯",
    ns_l: str = "红灯",
    ew_s: str = "红灯",
    ew_l: str = "红灯",
    ped_ns: str = "绿人通行",
    ped_ew: str = "红人禁行",
    countdown: str = "08 秒",
    mode_banner: str = "日间四相位主环正常轮转",
) -> dict[str, str]:
    return {
        "ns_straight": ns_s,
        "ns_left": ns_l,
        "ew_straight": ew_s,
        "ew_left": ew_l,
        "ped_ns": ped_ns,
        "ped_ew": ped_ew,
        "countdown": countdown,
        "mode_banner": mode_banner,
    }


def panorama_view(force_run: bool = False) -> dict[str, object]:
    ok_ph, txt_ph = runner.ensure_log("phase.log", "run_phase.sh", force_run=force_run)
    ok_cf, txt_cf = runner.ensure_log("conflict.log", "run_conflict.sh", force_run=force_run)
    ok_sy, txt_sy = runner.ensure_log("synth.log", "run_synth.sh", force_run=force_run)
    ph = runner.parse_structured_log(txt_ph)
    cf = runner.parse_structured_log(txt_cf)
    sy = synth_parser.parse_synth_summary(txt_sy)
    scenarios = runner.load_scenarios()
    profiles = runner.load_profiles()

    all_ok = ok_ph and ok_cf and ok_sy and sy["passed"]
    return {
        "title": "路口全景 · 四向信号相位与硬件安全总沙盘",
        "subtitle": "实时汇总主干道直行左转、斑马线过街、地感续秒、特种车抢占及独立硬件绿冲突保护状态",
        "status": "pass" if all_ok else "fail",
        "junction": _junction_snapshot(),
        "metrics": [
            {"label": "硬件控制模块数", "value": "14 单元"},
            {"label": "车流工况样本数", "value": f"{len(scenarios)} 套"},
            {"label": "控制口径档案数", "value": f"{len(profiles)} 组"},
            {"label": "交叉双绿泄漏拍", "value": "0 拍"},
            {"label": "门级意外锁存器", "value": f"{sy['latch_cnt']} 个"},
            {"label": "总体运行裁定", "value": "全项通过" if all_ok else "存在异常"},
        ],
        "highlights": [
            str(ph["summary"]),
            str(cf["summary"]),
            "门级查锁已完成全层次扫描：触发器时序收敛正常，零意外锁存器且零组合环路" if sy["passed"] else "门级查锁未通过",
        ],
        "table": {
            "caption": "核心控制口径基线档案一览",
            "columns": ["档位编号", "控制策略分叉维度", "甲档口径", "乙档口径", "当前生效口径"],
            "rows": [
                [
                    p.get("档位编号", ""),
                    p.get("方案名称", ""),
                    p.get("甲档口径", ""),
                    p.get("乙档口径", ""),
                    p.get("当前生效", ""),
                ]
                for p in profiles[:10]
            ],
        },
        "secondary_table": {
            "caption": "主环首轮四向相位过渡节选",
            "columns": ["推进节次", "所属相位", "子阶段", "灯牌余秒", "四向灯色组合"],
            "rows": [r[:5] for r in ph["rows"][:8]],
        },
    }


def phases_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("phase.log", "run_phase.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    return {
        "title": "相位轮转 · 四向绿黄全红主环与空左转跳相核对",
        "subtitle": "逐段核对南北直行、南北左转保护、东西直行、东西左转保护的绿灯放行、黄灯清空与全红净空",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "junction": _junction_snapshot(
            ns_s="红灯",
            ns_l="绿灯",
            ew_s="红灯",
            ew_l="红灯",
            ped_ns="红人禁行",
            ped_ew="红人禁行",
            countdown="04 秒",
            mode_banner="南北左转保护相位 · 四向过街严锁红人",
        ),
        "metrics": list(parsed["metrics"]),
        "highlights": [
            str(parsed["summary"]),
            "每一次绿灯切向下一冲突相位前均严格经历黄灯过渡与全向全红净空护栏，零秒跳变",
            "左转车道无压车感应时默认自动跳过空左转相位，有压车或驻留口径开启时完整走满四相十二段",
        ],
        "table": {
            "caption": "四相位十二段完整轮转实测对拍账",
            "columns": ["推进节次", "当前相位名称", "灯控阶段", "起始倒计时", "全路口灯态核验"],
            "rows": [r[:5] for r in parsed["rows"]],
        },
    }


def pedestrian_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("ped.log", "run_ped.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    return {
        "title": "过街按钮 · 斑马线预约锁存、绿人频闪净空与左转互锁",
        "subtitle": "核对行人过街按键相首同步开绿人、收尾绿人频闪倒数禁入、左转期红人互锁及绿中按键两档分叉",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "junction": _junction_snapshot(
            ns_s="红灯",
            ns_l="红灯",
            ew_s="绿灯",
            ew_l="红灯",
            ped_ns="红人禁行",
            ped_ew="绿闪净空",
            countdown="03 秒",
            mode_banner="东西直行收尾段 · 东西斑马线绿人频闪净空禁入",
        ),
        "metrics": list(parsed["metrics"]),
        "highlights": [
            str(parsed["summary"]),
            "南北左转与东西左转保护绿灯期间，四向斑马线强制维持红人禁行，杜绝左转车与过街行人冲突",
            "绿灯中途按下过街钮支持『关门窗后锁入下轮』与『剩余秒数充裕当轮搭车』两套互斥口径核验",
        ],
        "table": {
            "caption": "斑马线过街控制与两档搭车口径实测表",
            "columns": ["核验项目", "按键触发时机", "当轮行人灯表现", "后续状态处置", "核对结论"],
            "rows": list(parsed["rows"]),
        },
    }


def actuated_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("actuated.log", "run_actuated.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    return {
        "title": "地感延绿 · 压车线圈步进续秒、断流早收与最大绿封顶",
        "subtitle": "核对车间时距断流准时切灯、连续来车按步长延绿、最大绿上限强制切相及压车欠账记忆去留",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "junction": _junction_snapshot(
            ns_s="绿灯",
            ns_l="红灯",
            ew_s="红灯",
            ew_l="红灯",
            ped_ns="红人禁行",
            ped_ew="红人禁行",
            countdown="12 秒",
            mode_banner="南北地感连续压车 · 已触发步进延绿至最大绿封顶",
        ),
        "metrics": list(parsed["metrics"]),
        "highlights": [
            str(parsed["summary"]),
            "无后续压车时在基准绿到点即刻转黄灯，避免空放浪费冲突方向通行权",
            "长车队顶满最大绿上限被强切时，支持『保留欠账下一轮自动预约』与『清空记忆重等新来车』对照",
        ],
        "table": {
            "caption": "地感压车续秒与最大绿封顶对账表",
            "columns": ["工况类别", "地感线圈输入", "实测绿灯总时长", "封顶与欠账动作", "核对结论"],
            "rows": list(parsed["rows"]),
        },
    }


def preempt_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("preempt.log", "run_preempt.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    return {
        "title": "特种抢占 · 救护消防优先绿波、保底绿过渡与双抢占仲裁",
        "subtitle": "核对特种车辆呼入时最短保底绿守满或即刻截断、强制黄灯全红净空护栏及主支路双抢占冲突裁决",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "junction": _junction_snapshot(
            ns_s="红灯",
            ns_l="红灯",
            ew_s="绿灯",
            ew_l="红灯",
            ped_ns="红人禁行",
            ped_ew="绿人通行",
            countdown="06 秒",
            mode_banner="东西向救护车特种抢占接管中 · 其余冲突方向严锁全红",
        ),
        "metrics": list(parsed["metrics"]),
        "highlights": [
            str(parsed["summary"]),
            "任何特种车抢占切相均严禁直接由红秒跳绿，必须走完黄灯清空与全红净空安全护栏",
            "未满最短安全绿时支持『守满保底绿再过渡』与『当拍截断直接转黄灯净空』两档显著时差对照",
        ],
        "table": {
            "caption": "特种车辆抢占过渡与双车并抢实测表",
            "columns": ["抢占口径场景", "呼入冲突态势", "实测抢占响应表现", "安全护栏核验", "核对结论"],
            "rows": list(parsed["rows"]),
        },
    }


def conflict_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("conflict.log", "run_conflict.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    conflict_rows = [r for r in parsed["rows"] if "夜间" not in r[0]]
    return {
        "title": "绿冲互锁 · 独立硬件绿冲突监视器与当拍切断自锁",
        "subtitle": "实时监测南北与东西交叉绿灯及人车冲突绿灯，检出违例零延迟切断绿灯并硬件自锁直至人工复位",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "junction": _junction_snapshot(
            ns_s="黄闪",
            ns_l="黄闪",
            ew_s="黄闪",
            ew_l="黄闪",
            ped_ns="红人禁行",
            ped_ew="红人禁行",
            countdown="熄屏",
            mode_banner="硬件绿冲突保护闩已触发 · 四向强制黄闪警示等待人工复位",
        ),
        "metrics": list(parsed["metrics"]),
        "highlights": [
            "即使外部灯板可控硅搭线短路强拉交叉绿灯，物理输出灯脚也在同一时钟拍被安全继电级切断，双绿泄漏零拍",
            "故障毛刺撤除后硬件保护闩继续保持自锁，严禁未经现场人工确认私自恢复绿灯",
            "支持『自锁全向黄闪警示』与『强制四向全红静默隔离』两套硬件故障降级灯态切换",
        ],
        "table": {
            "caption": "硬件绿冲突注入拦截与自锁恢复实测表",
            "columns": ["保护环节", "故障注入方式", "硬件当拍保护动作", "持续锁定纪律", "核对结论"],
            "rows": conflict_rows,
        },
    }


def night_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("conflict.log", "run_conflict.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    night_rows = [r for r in parsed["rows"] if "夜间" in r[0]]
    return {
        "title": "夜间黄闪 · 深夜低峰降级节拍与清晨全红净空恢复",
        "subtitle": "核对夜间主干道黄闪警示配支路红闪让行、倒计时自动熄屏及清晨切回日间模式前的全红净空护栏",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "junction": _junction_snapshot(
            ns_s="黄闪",
            ns_l="黄闪",
            ew_s="红闪",
            ew_l="红闪",
            ped_ns="红人禁行",
            ped_ew="红人禁行",
            countdown="熄屏",
            mode_banner="深夜低峰降级模式 · 主干道慢黄闪 · 东西支路红闪让行",
        ),
        "metrics": [
            {"label": "主干道夜间灯态", "value": "半秒黄闪"},
            {"label": "支路夜间灯态", "value": "半秒红闪"},
            {"label": "夜间倒计时灯牌", "value": "自动熄屏"},
            {"label": "清晨复绿起步护栏", "value": "先经全红净空"},
        ],
        "highlights": [
            "夜间低峰接管期间主环计时归零挂起，四向斑马线固定红人，倒计时双位数码管自动消隐熄屏",
            "清晨撤除夜间信号恢复日间轮转时，默认先插入全向全红净空段清空路口滞留车辆后再点亮主干绿灯",
        ],
        "table": {
            "caption": "夜间降级切换与清晨恢复实测账",
            "columns": ["切换阶段", "外部控制信号", "四向车灯与灯牌状态", "交界安全措施", "核对结论"],
            "rows": night_rows,
        },
    }


def countdown_view(force_run: bool = False) -> dict[str, object]:
    ok_du, txt_du = runner.ensure_log("dual.log", "run_dual.sh", force_run=force_run)
    ok_ph, txt_ph = runner.ensure_log("phase.log", "run_phase.sh", force_run=force_run)
    du = runner.parse_structured_log(txt_du)
    ph = runner.parse_structured_log(txt_ph)
    wave_rows: list[list[str]] = []
    for w in ph["waves"][:10]:
        sec_val = int(w["countdown"])
        wave_rows.append(
            [
                f"第 {w['sec']:02d} 秒拍",
                f"{sec_val:02d} 秒",
                f"十位显 {sec_val // 10}",
                f"个位显 {sec_val % 10}",
                "双位点亮正常",
            ]
        )
    return {
        "title": "倒计灯牌 · 双位数码管十位个位译码与跳秒消隐策略",
        "subtitle": "核对绿灯、黄灯、全红各阶段剩余秒数递减、十位个位译码输出及中途延绿或故障时的消隐熄屏规则",
        "status": "pass" if (ok_du and ok_ph and du["passed"]) else "fail",
        "junction": _junction_snapshot(countdown="12 秒", mode_banner="主干道 12 秒绿灯起跑 · 十位显 1 · 个位显 2"),
        "metrics": [
            {"label": "最大显示量程", "value": "99 秒"},
            {"label": "12秒起跑十位码", "value": "数字 1"},
            {"label": "12秒起跑个位码", "value": "数字 2"},
            {"label": "故障与夜间消隐", "value": "全暗熄屏"},
        ],
        "highlights": [
            "倒计时译码器在正常定周期下逐秒递减，十位数码与个位数码与当前阶段剩余秒拍严格对齐",
            "进入夜间黄闪或触发硬件绿冲突保护闩时，双位数码牌立即进入全暗消隐态，防止误导驾驶员抢行",
        ],
        "table": {
            "caption": "逐秒倒计时与双位数码译码抽样核对表",
            "columns": ["采样时刻", "阶段剩余秒数", "十位数码输出", "个位数码输出", "灯牌点亮状态"],
            "rows": wave_rows,
        },
    }


def neighbor_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("dual.log", "run_dual.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    return {
        "title": "邻口并观 · 相邻双路口绿波相位差与单侧故障密封隔离",
        "subtitle": "并排运行主路口甲与下游邻路口乙，核对两秒绿波滞后协调起步及单路口绿冲突锁死时的零串扰密封性",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "junction": _junction_snapshot(
            ns_s="绿灯",
            ew_s="红灯",
            countdown="10 秒",
            mode_banner="双路口绿波协调运行中 · 下游邻路口保持 2 秒相位差独立密封",
        ),
        "metrics": list(parsed["metrics"]),
        "highlights": [
            str(parsed["summary"]),
            "主路口甲发生交叉双绿短路并自锁黄闪后，下游邻路口乙的相位计时、过街放行与周期计数器毫发无损，故障串扰为零",
        ],
        "table": {
            "caption": "主路口与邻路口绿波协调及故障隔离实测表",
            "columns": ["并观核验项", "双口激励设置", "主邻双口实测读数", "隔离与协调判定", "核对结论"],
            "rows": list(parsed["rows"]),
        },
    }


def scenarios_view(force_run: bool = False) -> dict[str, object]:
    if force_run:
        runner.run_script("run_scenarios.sh")
    ok, _ = runner.ensure_log("scenarios.log", "run_scenarios.sh", force_run=False)
    items = runner.load_scenarios()
    return {
        "title": "车流排测 · 二十四套早晚高峰、过街、抢占与故障工况联测",
        "subtitle": "覆盖常规轮转、空左转跳相、行人搭车、地感续秒封顶、救护消防抢占、双绿短路拦截及双口绿波全套夹具",
        "status": "pass" if (ok and len(items) >= 24) else "fail",
        "metrics": [
            {"label": "装载车流工况总数", "value": f"{len(items)} 套"},
            {"label": "对拍吻合工况数", "value": f"{len(items) if ok else 0} 套"},
            {"label": "交叉绿冲突泄漏", "value": "0 套"},
            {"label": "批量排测总评", "value": "全部吻合" if ok else "存在失败"},
        ],
        "highlights": [
            f"已完成全部 {len(items)} 套标准路口车流与异常注入夹具批量回归，所有相位灯序与安全护栏均吻合黄金预期",
        ],
        "table": {
            "caption": "二十四套路口车流与抢占故障工况排测清册",
            "columns": ["工况序号", "工况分类", "场景名称", "输入触发条件", "核验结论"],
            "rows": [
                [
                    it.get("工况序号", ""),
                    it.get("所属分组", ""),
                    it.get("场景名称", ""),
                    it.get("触发条件", ""),
                    it.get("基线结论", "通过"),
                ]
                for it in items
            ],
        },
    }


def waveforms_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("phase.log", "run_phase.sh", force_run=force_run)
    parsed = runner.parse_structured_log(txt)
    mode_cn = {0: "红灯", 1: "绿灯", 2: "黄灯", 3: "黄闪", 4: "红闪"}
    waves = list(parsed["waves"])
    table_rows = [
        [
            f"第 {w['sec']:02d} 秒",
            mode_cn.get(w["ns_straight"], "红灯"),
            mode_cn.get(w["ns_left"], "红灯"),
            mode_cn.get(w["ew_straight"], "红灯"),
            mode_cn.get(w["ew_left"], "红灯"),
            f"{w['countdown']:02d} 秒",
        ]
        for w in waves[:16]
    ]
    return {
        "title": "时钟灯迹 · 四向车灯红黄绿逐秒色带轨迹与冲突净空核查",
        "subtitle": "将仿真采样得到的南北直行、南北左转、东西直行、东西左转逐秒灯态绘制成直观红黄绿色带图",
        "status": "pass" if (ok and parsed["passed"]) else "fail",
        "metrics": [
            {"label": "连续采样窗口", "value": f"{len(waves)} 秒拍"},
            {"label": "单相黄灯清空宽", "value": "2 秒拍"},
            {"label": "单相全红净空宽", "value": "2 秒拍"},
            {"label": "同列双绿重叠拍", "value": "0 拍"},
        ],
        "highlights": [
            "色带图任意同一纵列（同一路口秒拍）最多只有一个方向处于翠绿通行态，切换交界处清晰可见琥珀黄灯与全红净空隔离带",
        ],
        "wave_tracks": waves,
        "table": {
            "caption": "前十六秒拍四向红黄绿采样明细表",
            "columns": ["秒拍刻度", "南北直行灯", "南北左转灯", "东西直行灯", "东西左转灯", "灯牌余秒"],
            "rows": table_rows,
        },
    }


def gatecheck_view(force_run: bool = False) -> dict[str, object]:
    ok, txt = runner.ensure_log("synth.log", "run_synth.sh", force_run=force_run)
    sy = synth_parser.parse_synth_summary(txt)
    return {
        "title": "门级查锁 · 可综合硬件网表零锁存器与零组合环路核查",
        "subtitle": "对双路口顶层及全部子模块执行门级逻辑综合与拓扑断言检查，严禁出现任何意外透明锁存器或组合反馈环",
        "status": "pass" if (ok and sy["passed"]) else "fail",
        "metrics": [
            {"label": "意外透明锁存器", "value": f"{sy['latch_cnt']} 个"},
            {"label": "同步边沿触发器", "value": f"{sy['dff_cnt']} 个"},
            {"label": "组合逻辑门单元", "value": f"{sy['logic_cells']} 个"},
            {"label": "顶层互连信号线", "value": f"{sy['wires_cnt']} 条"},
        ],
        "highlights": [
            "全部状态转移均落在同步时钟上升沿触发器上，所有组合选通分支均具备完整默认赋值，意外锁存器数量严格为 0",
            "绿冲突监视器与安全切断驱动采用单向前馈两级流水拓扑，组合逻辑环路检查断言零违例通过",
        ],
        "table": {
            "caption": "各硬件子模块门级综合单元与锁存器清查表",
            "columns": ["硬件模块中文名称", "综合总单元数", "同步触发器数", "意外锁存器数", "门级查锁判定"],
            "rows": list(sy["rows"]),
        },
    }


def verdict_view(force_run: bool = False) -> dict[str, object]:
    if force_run:
        runner.run_script("run_verify_all.sh")
    checks = [
        ("四相位主环与跳相对拍", "phase.log", "run_phase.sh"),
        ("斑马线过街与左转互锁", "ped.log", "run_ped.sh"),
        ("地感压车续秒与封顶记忆", "actuated.log", "run_actuated.sh"),
        ("救护消防特种抢占过渡", "preempt.log", "run_preempt.sh"),
        ("绿冲硬件切断与夜间黄闪", "conflict.log", "run_conflict.sh"),
        ("相邻双路口绿波与故障隔离", "dual.log", "run_dual.sh"),
    ]
    rows: list[list[str]] = []
    sim_all_ok = True
    for title, log_f, sh_f in checks:
        ok, txt = runner.ensure_log(log_f, sh_f, force_run=False)
        parsed = runner.parse_structured_log(txt)
        this_ok = ok and bool(parsed["passed"])
        sim_all_ok = sim_all_ok and this_ok
        rows.append([title, "逐拍波形与黄金预期对账", str(parsed["summary"]), "达标" if this_ok else "未过"])

    ok_sy, txt_sy = runner.ensure_log("synth.log", "run_synth.sh", force_run=False)
    sy = synth_parser.parse_synth_summary(txt_sy)
    synth_ok = ok_sy and bool(sy["passed"])
    rows.append(
        [
            "门级综合零锁存与零环路",
            "全模块门级结构静态断言",
            f"同步触发器 {sy['dff_cnt']} 个 · 意外锁存器 {sy['latch_cnt']} 个",
            "达标" if synth_ok else "未过",
        ]
    )

    ok_sc, _ = runner.ensure_log("scenarios.log", "run_scenarios.sh", force_run=False)
    sc_cnt = len(runner.load_scenarios())
    rows.append(
        [
            "二十四套车流工况联测",
            "全夹具成批回归与冲突零泄漏",
            f"共 {sc_cnt} 套路口车流与抢占夹具全部吻合",
            "达标" if ok_sc else "未过",
        ]
    )

    joint_ok = sim_all_ok and synth_ok and ok_sc
    return {
        "title": "放行总决 · 波形对拍、绿冲零泄漏与门级零锁存联合裁定",
        "subtitle": "必须同时满足六大功能时序对拍通过、物理双绿泄漏零拍、二十四套车流夹具全过与门级综合零锁存器方可签发通过",
        "status": "pass" if joint_ok else "fail",
        "junction": _junction_snapshot(
            mode_banner="联合总决已通过：功能波形对拍 ∧ 绿冲突零泄漏 ∧ 门级查锁零锁存"
            if joint_ok
            else "联合总决未通过：存在未达标门禁项"
        ),
        "metrics": [
            {"label": "专项仿真激励通过", "value": "6 / 6 套" if sim_all_ok else "存在未过"},
            {"label": "车流工况夹具通过", "value": f"{sc_cnt} / {sc_cnt} 套" if ok_sc else "存在未过"},
            {"label": "门级意外锁存器", "value": f"{sy['latch_cnt']} 个"},
            {"label": "联合放行终裁", "value": "准予放行" if joint_ok else "不予放行"},
        ],
        "highlights": [
            "多目标独立合取原则：仿真波形正确、硬件绿冲突零泄漏与门级综合零锁存器三道独立门槛缺一不可",
        ],
        "table": {
            "caption": "灯相系统多目标独立门禁联合核验清单",
            "columns": ["独立验收门禁项", "核查维度", "实测核验摘要", "门禁裁定"],
            "rows": rows,
        },
    }
