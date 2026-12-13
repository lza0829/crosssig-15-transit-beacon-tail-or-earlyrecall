"""仿真与门级查锁脚本执行器。"""

from __future__ import annotations

import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SCRIPTS_DIR = ROOT / "scripts"
RUNS_DIR = ROOT / "data" / "runs"
SCENARIOS_DIR = ROOT / "data" / "scenarios"
PROFILES_DIR = ROOT / "configs" / "profiles"


def run_script(script_name: str, timeout: int = 180) -> tuple[bool, str]:
    script_path = SCRIPTS_DIR / script_name
    RUNS_DIR.mkdir(parents=True, exist_ok=True)
    proc = subprocess.run(
        ["sh", str(script_path)],
        cwd=str(ROOT),
        capture_output=True,
        text=True,
        timeout=timeout,
    )
    combined = ((proc.stdout or "") + "\n" + (proc.stderr or "")).strip()
    return proc.returncode == 0, combined


def ensure_log(log_name: str, script_name: str, force_run: bool = False) -> tuple[bool, str]:
    target = RUNS_DIR / log_name
    if force_run or not target.exists():
        ok, _ = run_script(script_name)
        if not target.exists():
            return ok, ""
        return ok, target.read_text(encoding="utf-8", errors="replace")
    content = target.read_text(encoding="utf-8", errors="replace")
    ok = ("RESULT|PASS" in content) or ("SYNTH_PASS" in content) or ("SCENARIOS_PASS" in content)
    return ok, content


def parse_structured_log(log_text: str) -> dict[str, object]:
    rows: list[list[str]] = []
    metrics: list[dict[str, str]] = []
    waves: list[dict[str, int]] = []
    passed = False
    summary = "等待运行核验"

    for raw in log_text.splitlines():
        line = raw.strip()
        if not line:
            continue
        parts = [p.strip() for p in line.split("|")]
        tag = parts[0]
        if tag == "ROW" and len(parts) >= 6:
            rows.append(parts[1:6])
        elif tag == "METRIC" and len(parts) >= 3:
            metrics.append({"label": parts[1], "value": parts[2]})
        elif tag == "WAVE" and len(parts) >= 7:
            try:
                waves.append(
                    {
                        "sec": int(parts[1]),
                        "ns_straight": int(parts[2]),
                        "ns_left": int(parts[3]),
                        "ew_straight": int(parts[4]),
                        "ew_left": int(parts[5]),
                        "countdown": int(parts[6]),
                    }
                )
            except ValueError:
                continue
        elif tag == "RESULT" and len(parts) >= 3:
            passed = parts[1] == "PASS"
            summary = parts[2]
    return {
        "passed": passed,
        "summary": summary,
        "rows": rows,
        "metrics": metrics,
        "waves": waves,
    }


def load_scenarios() -> list[dict[str, str]]:
    items: list[dict[str, str]] = []
    if not SCENARIOS_DIR.exists():
        return items
    for p in sorted(SCENARIOS_DIR.glob("*.scn")):
        row: dict[str, str] = {}
        for line in p.read_text(encoding="utf-8").splitlines():
            if "=" in line:
                k, v = line.split("=", 1)
                row[k.strip()] = v.strip()
        if row:
            items.append(row)
    return items


def load_profiles() -> list[dict[str, str]]:
    items: list[dict[str, str]] = []
    if not PROFILES_DIR.exists():
        return items
    for p in sorted(PROFILES_DIR.glob("*/profile.cfg")):
        row: dict[str, str] = {}
        for line in p.read_text(encoding="utf-8").splitlines():
            if "=" in line:
                k, v = line.split("=", 1)
                row[k.strip()] = v.strip()
        if row:
            items.append(row)
    return items
