import React, { useEffect, useState } from "react";

const QUADRANTS = [
  {
    zone: "相位与过街",
    items: [
      { key: "panorama", label: "路口全景", api: "/api/panorama" },
      { key: "phases", label: "相位轮转", api: "/api/phases" },
      { key: "pedestrian", label: "过街按钮", api: "/api/pedestrian" }
    ]
  },
  {
    zone: "感应与抢占",
    items: [
      { key: "actuated", label: "地感延绿", api: "/api/actuated" },
      { key: "preempt", label: "特种抢占", api: "/api/preempt" },
      { key: "night", label: "夜间黄闪", api: "/api/night" }
    ]
  },
  {
    zone: "联锁与灯牌",
    items: [
      { key: "conflict", label: "绿冲互锁", api: "/api/conflict" },
      { key: "countdown", label: "倒计灯牌", api: "/api/countdown" },
      { key: "neighbor", label: "邻口并观", api: "/api/neighbor" }
    ]
  },
  {
    zone: "排测与查锁",
    items: [
      { key: "scenarios", label: "车流排测", api: "/api/scenarios" },
      { key: "waveforms", label: "时钟灯迹", api: "/api/waveforms" },
      { key: "gatecheck", label: "门级查锁", api: "/api/gatecheck" },
      { key: "verdict", label: "放行总决", api: "/api/verdict" }
    ]
  }
];

const ALL_ITEMS = QUADRANTS.flatMap((q) => q.items);

function lampColor(text) {
  const s = String(text || "");
  if (s.includes("绿")) return "#0f8b57";
  if (s.includes("黄")) return "#d9820b";
  if (s.includes("红")) return "#c92a2a";
  return "#64748b";
}

function renderCell(cell) {
  const s = String(cell ?? "");
  if (["通过", "吻合", "达标", "零锁存合格", "准予放行"].includes(s)) {
    return <span className="tag-badge tag-green">{s}</span>;
  }
  if (s.includes("失败") || s.includes("未过") || s.includes("违例")) {
    return <span className="tag-badge tag-red">{s}</span>;
  }
  if (s === "绿灯" || s.includes("绿人")) {
    return <span className="tag-badge tag-green">{s}</span>;
  }
  if (s === "黄灯" || s.includes("黄闪") || s.includes("绿闪")) {
    return <span className="tag-badge tag-amber">{s}</span>;
  }
  if (s === "红灯" || s.includes("红闪") || s.includes("红人")) {
    return <span className="tag-badge tag-red">{s}</span>;
  }
  return s;
}

function JunctionCompassSvg({ junction }) {
  const j = junction || {
    ns_straight: "绿灯",
    ns_left: "红灯",
    ew_straight: "红灯",
    ew_left: "红灯",
    ped_ns: "绿人通行",
    ped_ew: "红人禁行",
    countdown: "08 秒",
    mode_banner: "四相位主环正常轮转"
  };

  return (
    <div className="sandbox-card">
      <div className="card-heading">
        <span>十字街口实时信号灯沙盘</span>
        <span style={{ fontSize: "12px", color: "#526071", fontWeight: 500 }}>
          {j.mode_banner}
        </span>
      </div>
      <svg viewBox="0 0 360 250" width="100%" height="230" aria-label="十字路口信号沙盘">
        <rect x="0" y="0" width="360" height="250" rx="10" fill="#e9eff6" />
        {/* 纵向南北主干道与横向东西支路 */}
        <rect x="132" y="0" width="96" height="250" fill="#334155" />
        <rect x="0" y="78" width="360" height="94" fill="#334155" />
        {/* 车道中心虚线 */}
        <line x1="180" y1="6" x2="180" y2="72" stroke="#cbd5e1" strokeDasharray="6 6" strokeWidth="2" />
        <line x1="180" y1="178" x2="180" y2="244" stroke="#cbd5e1" strokeDasharray="6 6" strokeWidth="2" />
        <line x1="8" y1="125" x2="124" y2="125" stroke="#cbd5e1" strokeDasharray="6 6" strokeWidth="2" />
        <line x1="236" y1="125" x2="352" y2="125" stroke="#cbd5e1" strokeDasharray="6 6" strokeWidth="2" />

        {/* 四侧斑马线 */}
        {[140, 154, 168, 184, 198, 212].map((x) => (
          <React.Fragment key={x}>
            <rect x={x} y="64" width="7" height="12" fill="#f8fafc" rx="1" />
            <rect x={x} y="174" width="7" height="12" fill="#f8fafc" rx="1" />
          </React.Fragment>
        ))}
        {[86, 100, 114, 130, 144, 158].map((y) => (
          <React.Fragment key={y}>
            <rect x="118" y={y} width="12" height="7" fill="#f8fafc" rx="1" />
            <rect x="230" y={y} width="12" height="7" fill="#f8fafc" rx="1" />
          </React.Fragment>
        ))}

        {/* 中央双位倒计时电子灯牌 */}
        <rect x="144" y="98" width="72" height="54" rx="8" fill="#0f172a" stroke="#94a3b8" strokeWidth="1.5" />
        <text x="180" y="116" textAnchor="middle" fill="#94a3b8" fontSize="10">
          倒计灯牌
        </text>
        <text x="180" y="140" textAnchor="middle" fill="#38bdf8" fontSize="17" fontWeight="700" fontFamily="monospace">
          {j.countdown}
        </text>

        {/* 北侧与南侧（南北向信号牌） */}
        <rect x="14" y="12" width="106" height="54" rx="7" fill="#ffffff" stroke="#cbd5e1" />
        <circle cx="28" cy="28" r="6" fill={lampColor(j.ns_straight)} />
        <text x="40" y="32" fontSize="11" fill="#1f2937">南北直行：{j.ns_straight}</text>
        <circle cx="28" cy="49" r="6" fill={lampColor(j.ns_left)} />
        <text x="40" y="53" fontSize="11" fill="#1f2937">南北左转：{j.ns_left}</text>

        {/* 东侧与西侧（东西向信号牌） */}
        <rect x="240" y="12" width="106" height="54" rx="7" fill="#ffffff" stroke="#cbd5e1" />
        <circle cx="254" cy="28" r="6" fill={lampColor(j.ew_straight)} />
        <text x="266" y="32" fontSize="11" fill="#1f2937">东西直行：{j.ew_straight}</text>
        <circle cx="254" cy="49" r="6" fill={lampColor(j.ew_left)} />
        <text x="266" y="53" fontSize="11" fill="#1f2937">东西左转：{j.ew_left}</text>

        {/* 行人过街灯状态牌 */}
        <rect x="14" y="186" width="106" height="48" rx="7" fill="#ffffff" stroke="#cbd5e1" />
        <circle cx="28" cy="210" r="6" fill={lampColor(j.ped_ns)} />
        <text x="40" y="206" fontSize="10.5" fill="#526071">南北斑马线</text>
        <text x="40" y="221" fontSize="11" fontWeight="700" fill="#1f2937">{j.ped_ns}</text>

        <rect x="240" y="186" width="106" height="48" rx="7" fill="#ffffff" stroke="#cbd5e1" />
        <circle cx="254" cy="210" r="6" fill={lampColor(j.ped_ew)} />
        <text x="266" y="206" fontSize="10.5" fill="#526071">东西斑马线</text>
        <text x="266" y="221" fontSize="11" fontWeight="700" fill="#1f2937">{j.ped_ew}</text>
      </svg>
    </div>
  );
}

function WaveRibbonCard({ tracks }) {
  if (!Array.isArray(tracks) || tracks.length === 0) return null;
  const lanes = [
    { key: "ns_straight", name: "南北直行车灯" },
    { key: "ns_left", name: "南北左转保护" },
    { key: "ew_straight", name: "东西直行车灯" },
    { key: "ew_left", name: "东西左转保护" }
  ];
  const codeColor = (v) => {
    if (v === 1) return "#0f8b57";
    if (v === 2 || v === 3) return "#d9820b";
    return "#c92a2a";
  };
  const cellW = 22;
  const leftPad = 112;
  const width = leftPad + tracks.length * cellW + 20;

  return (
    <div className="wave-card">
      <div className="card-heading">
        <span>四向车灯逐秒红黄绿色带采样图</span>
        <div className="wave-legend">
          <span>翠绿块：绿灯通行</span>
          <span>琥珀块：黄灯清空</span>
          <span>朱红块：红灯禁行与全红净空</span>
        </div>
      </div>
      <div style={{ overflowX: "auto" }}>
        <svg viewBox={`0 0 ${width} 175`} width="100%" height="175">
          {lanes.map((lane, rowIdx) => {
            const y = 18 + rowIdx * 34;
            return (
              <g key={lane.key}>
                <text x="8" y={y + 16} fontSize="12" fontWeight="600" fill="#1f2937">
                  {lane.name}
                </text>
                {tracks.map((pt, idx) => (
                  <rect
                    key={idx}
                    x={leftPad + idx * cellW}
                    y={y}
                    width={cellW - 3}
                    height="22"
                    rx="3"
                    fill={codeColor(pt[lane.key])}
                  />
                ))}
              </g>
            );
          })}
          {tracks.map((pt, idx) =>
            idx % 2 === 0 ? (
              <text
                key={idx}
                x={leftPad + idx * cellW + 8}
                y="164"
                textAnchor="middle"
                fontSize="10"
                fill="#526071"
                fontFamily="monospace"
              >
                {pt.sec}s
              </text>
            ) : null
          )}
        </svg>
      </div>
    </div>
  );
}

function StructuredTable({ table }) {
  if (!table || !Array.isArray(table.columns)) return null;
  return (
    <div className="table-card">
      <div className="card-heading">
        <span>{table.caption || "结构化核验明细表"}</span>
        <span style={{ fontSize: "12px", color: "#526071", fontWeight: 500 }}>
          共 {(table.rows || []).length} 条记录
        </span>
      </div>
      <div style={{ overflowX: "auto" }}>
        <table className="data-table">
          <thead>
            <tr>
              {table.columns.map((col, idx) => (
                <th key={idx}>{col}</th>
              ))}
            </tr>
          </thead>
          <tbody>
            {(table.rows || []).map((row, rIdx) => (
              <tr key={rIdx}>
                {row.map((cell, cIdx) => (
                  <td key={cIdx}>{renderCell(cell)}</td>
                ))}
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}

export default function App() {
  const [activeKey, setActiveKey] = useState("panorama");
  const [viewData, setViewData] = useState(null);
  const [loading, setLoading] = useState(false);
  const [errorMsg, setErrorMsg] = useState("");

  const activeItem = ALL_ITEMS.find((i) => i.key === activeKey) || ALL_ITEMS[0];

  async function loadView(item, isPost = false) {
    setLoading(true);
    setErrorMsg("");
    try {
      const resp = await fetch(item.api, { method: isPost ? "POST" : "GET" });
      if (!resp.ok) {
        throw new Error(`接口响应异常（状态码 ${resp.status}）`);
      }
      const data = await resp.json();
      setViewData(data);
    } catch (err) {
      setErrorMsg(err.message || "读取观测数据失败");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    loadView(activeItem, false);
  }, [activeKey]);

  const statusPass = (viewData?.status || "pass") === "pass";

  return (
    <div className="shell-wrap">
      <header className="crown-header">
        <div className="brand-cluster">
          <div className="signal-emblem" aria-hidden="true">
            <span className="signal-dot red" />
            <span className="signal-dot amber" />
            <span className="signal-dot green" />
          </div>
          <div>
            <h1 className="brand-title">灯相 · 十字路口信号相位与绿冲突硬件互锁中枢</h1>
            <p className="brand-sub">
              多向主环轮转 · 斑马线频闪净空 · 地感压车延绿 · 救护消防优先抢占 · 独立绿冲突切断与门级零锁存核查
            </p>
          </div>
        </div>
        <div className="crown-actions">
          <span className={`status-pill ${statusPass ? "pass" : "fail"}`}>
            {statusPass ? "当前门禁核验通过" : "检出待处置异常"}
          </span>
          <button
            type="button"
            className="rerun-btn"
            disabled={loading}
            onClick={() => loadView(activeItem, true)}
          >
            {loading ? "硬件仿真核验中…" : "现场重跑本页仿真"}
          </button>
        </div>
      </header>

      <nav className="quadrant-matrix" aria-label="四扇区功能象限导航">
        {QUADRANTS.map((quad) => (
          <div className="quadrant-box" key={quad.zone}>
            <span className="quadrant-tag">{quad.zone}</span>
            <div className="quadrant-slots">
              {quad.items.map((item) => (
                <button
                  key={item.key}
                  type="button"
                  className={`slot-btn ${activeKey === item.key ? "active" : ""}`}
                  onClick={() => setActiveKey(item.key)}
                >
                  {item.label}
                </button>
              ))}
            </div>
          </div>
        ))}
      </nav>

      {errorMsg ? (
        <div className="stage-banner" style={{ borderLeftColor: "#c92a2a" }}>
          <div>
            <h2>服务连接提示</h2>
            <p>{errorMsg}</p>
          </div>
        </div>
      ) : null}

      {viewData ? (
        <>
          <section className="stage-banner">
            <div>
              <h2>{viewData.title}</h2>
              <p>{viewData.subtitle}</p>
            </div>
            <span className={`tag-badge ${statusPass ? "tag-green" : "tag-red"}`}>
              {statusPass ? "本页核对吻合" : "本页存在违例"}
            </span>
          </section>

          {viewData.junction ? (
            <section className="upper-deck">
              <JunctionCompassSvg junction={viewData.junction} />
              <div className="summary-card">
                <div className="card-heading">
                  <span>关键硬件计量指标与核验结论</span>
                </div>
                <div className="metrics-grid">
                  {(viewData.metrics || []).map((m, idx) => (
                    <div className="metric-tile" key={idx}>
                      <div className="metric-label">{m.label}</div>
                      <div className="metric-value">{m.value}</div>
                    </div>
                  ))}
                </div>
                <ul className="highlight-list">
                  {(viewData.highlights || []).map((h, idx) => (
                    <li key={idx}>{h}</li>
                  ))}
                </ul>
              </div>
            </section>
          ) : (
            <section className="summary-card" style={{ marginTop: "16px" }}>
              <div className="card-heading">
                <span>关键硬件计量指标与核验结论</span>
              </div>
              <div className="metrics-grid" style={{ gridTemplateColumns: "repeat(4, minmax(0, 1fr))" }}>
                {(viewData.metrics || []).map((m, idx) => (
                  <div className="metric-tile" key={idx}>
                    <div className="metric-label">{m.label}</div>
                    <div className="metric-value">{m.value}</div>
                  </div>
                ))}
              </div>
              <ul className="highlight-list">
                {(viewData.highlights || []).map((h, idx) => (
                  <li key={idx}>{h}</li>
                ))}
              </ul>
            </section>
          )}

          {viewData.wave_tracks ? <WaveRibbonCard tracks={viewData.wave_tracks} /> : null}

          <section className={`tables-deck ${viewData.secondary_table ? "dual" : ""}`}>
            <StructuredTable table={viewData.table} />
            {viewData.secondary_table ? <StructuredTable table={viewData.secondary_table} /> : null}
          </section>
        </>
      ) : null}
    </div>
  );
}
