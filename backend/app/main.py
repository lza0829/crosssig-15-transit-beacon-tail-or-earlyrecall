"""灯相结构化观测接口：严格过滤并确保输出均为中文结构化展示对象，杜绝原始报文外露。"""

from __future__ import annotations

from typing import Any

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from harness import views

app = FastAPI(title="灯相 · 十字路口交通信号相位与绿冲突硬件互锁观测中枢", version="1.0.0")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)


def _clean_text(val: Any) -> str:
    text = str(val or "").strip()
    if text.startswith("{") or text.startswith("["):
        return ""
    return text


def _sanitize(payload: dict[str, Any]) -> dict[str, Any]:
    highlights = [_clean_text(x) for x in (payload.get("highlights") or [])]
    highlights = [x for x in highlights if x]

    out: dict[str, Any] = {
        "title": _clean_text(payload.get("title")),
        "subtitle": _clean_text(payload.get("subtitle")),
        "status": _clean_text(payload.get("status") or "pass"),
        "metrics": [
            {"label": _clean_text(m.get("label")), "value": _clean_text(m.get("value"))}
            for m in (payload.get("metrics") or [])
        ],
        "highlights": highlights,
    }
    if payload.get("junction") is not None:
        out["junction"] = {k: _clean_text(v) for k, v in payload["junction"].items()}
    if payload.get("table") is not None:
        tbl = payload["table"]
        out["table"] = {
            "caption": _clean_text(tbl.get("caption")),
            "columns": [_clean_text(c) for c in (tbl.get("columns") or [])],
            "rows": [[_clean_text(cell) for cell in row] for row in (tbl.get("rows") or [])],
        }
    if payload.get("secondary_table") is not None:
        stbl = payload["secondary_table"]
        out["secondary_table"] = {
            "caption": _clean_text(stbl.get("caption")),
            "columns": [_clean_text(c) for c in (stbl.get("columns") or [])],
            "rows": [[_clean_text(cell) for cell in row] for row in (stbl.get("rows") or [])],
        }
    if payload.get("wave_tracks") is not None:
        out["wave_tracks"] = payload["wave_tracks"]
    return out


@app.get("/api/health")
def api_health():
    return {"status": "pass", "service": "crosssig", "ready": True}


@app.get("/api/panorama")
def get_panorama():
    return _sanitize(views.panorama_view(force_run=False))


@app.post("/api/panorama")
def run_panorama():
    return _sanitize(views.panorama_view(force_run=True))


@app.get("/api/phases")
def get_phases():
    return _sanitize(views.phases_view(force_run=False))


@app.post("/api/phases")
def run_phases():
    return _sanitize(views.phases_view(force_run=True))


@app.get("/api/pedestrian")
def get_pedestrian():
    return _sanitize(views.pedestrian_view(force_run=False))


@app.post("/api/pedestrian")
def run_pedestrian():
    return _sanitize(views.pedestrian_view(force_run=True))


@app.get("/api/actuated")
def get_actuated():
    return _sanitize(views.actuated_view(force_run=False))


@app.post("/api/actuated")
def run_actuated():
    return _sanitize(views.actuated_view(force_run=True))


@app.get("/api/preempt")
def get_preempt():
    return _sanitize(views.preempt_view(force_run=False))


@app.post("/api/preempt")
def run_preempt():
    return _sanitize(views.preempt_view(force_run=True))


@app.get("/api/conflict")
def get_conflict():
    return _sanitize(views.conflict_view(force_run=False))


@app.post("/api/conflict")
def run_conflict():
    return _sanitize(views.conflict_view(force_run=True))


@app.get("/api/night")
def get_night():
    return _sanitize(views.night_view(force_run=False))


@app.post("/api/night")
def run_night():
    return _sanitize(views.night_view(force_run=True))


@app.get("/api/countdown")
def get_countdown():
    return _sanitize(views.countdown_view(force_run=False))


@app.post("/api/countdown")
def run_countdown():
    return _sanitize(views.countdown_view(force_run=True))


@app.get("/api/neighbor")
def get_neighbor():
    return _sanitize(views.neighbor_view(force_run=False))


@app.post("/api/neighbor")
def run_neighbor():
    return _sanitize(views.neighbor_view(force_run=True))


@app.get("/api/scenarios")
def get_scenarios():
    return _sanitize(views.scenarios_view(force_run=False))


@app.post("/api/scenarios")
def run_scenarios():
    return _sanitize(views.scenarios_view(force_run=True))


@app.get("/api/waveforms")
def get_waveforms():
    return _sanitize(views.waveforms_view(force_run=False))


@app.post("/api/waveforms")
def run_waveforms():
    return _sanitize(views.waveforms_view(force_run=True))


@app.get("/api/gatecheck")
def get_gatecheck():
    return _sanitize(views.gatecheck_view(force_run=False))


@app.post("/api/gatecheck")
def run_gatecheck():
    return _sanitize(views.gatecheck_view(force_run=True))


@app.get("/api/verdict")
def get_verdict():
    return _sanitize(views.verdict_view(force_run=False))


@app.post("/api/verdict")
def run_verdict():
    return _sanitize(views.verdict_view(force_run=True))
