import { run } from 'uebersicht'

export const refreshFrequency = 3600000

export const command = `bash "$HOME/Library/Application Support/Übersicht/widgets/linkedin-activity/fetch-data.sh" 2>/dev/null || echo '{"error":true}'`

// ── Design System: Dark Theme ───────────────────────────────────────────────
const C = {
  bg:        "#0a0e1a",
  surface:   "#111827",
  surface2:  "#1a2236",
  border:    "#1e293b",
  text:      "#e2e8f0",
  dim:       "#a8b8cc",
  muted:     "#6b7a8d",
  accent:    "#2dd4bf",
  accent20:  "rgba(45,212,191,0.20)",
  accent10:  "rgba(45,212,191,0.10)",
  accent05:  "rgba(45,212,191,0.05)",
  green:     "#4ade80",
  blue:      "#60a5fa",
  amber:     "#fbbf24",
  red:       "#f87171",
}

const SANS  = "-apple-system, 'SF Pro Display', 'SF Pro Text', sans-serif"
const MONO  = "'SF Mono', 'JetBrains Mono', 'Fira Code', 'Menlo', monospace"

const keyframes = `
@keyframes fillBar { from { width: 0%; } }
@keyframes fadeUp {
  from { opacity: 0; transform: translateY(12px); }
  to { opacity: 1; transform: translateY(0); }
}
`

// ── Drag & Drop ─────────────────────────────────────────────────────────────
const STORAGE_KEY = "linkedin-widget-pos"

function getSavedPos() {
  try {
    const s = localStorage.getItem(STORAGE_KEY)
    if (s) return JSON.parse(s)
  } catch (_) {}
  return null
}

function startDrag(e) {
  if (e.target.tagName === "IMG" || e.target.closest("[data-clickable]")) return
  e.preventDefault()
  const widget = e.currentTarget.closest("[data-draggable]")
  if (!widget) return
  const rect = widget.getBoundingClientRect()
  const ox = e.clientX - rect.left
  const oy = e.clientY - rect.top
  widget.style.transition = "none"

  const onMove = (ev) => {
    widget.style.left = (ev.clientX - ox) + "px"
    widget.style.top = (ev.clientY - oy) + "px"
    widget.style.right = "auto"
    widget.style.bottom = "auto"
  }

  const onUp = () => {
    document.removeEventListener("mousemove", onMove)
    document.removeEventListener("mouseup", onUp)
    widget.style.transition = ""
    localStorage.setItem(STORAGE_KEY, JSON.stringify({
      left: widget.style.left,
      top: widget.style.top,
    }))
  }

  document.addEventListener("mousemove", onMove)
  document.addEventListener("mouseup", onUp)
}

// ── Styles (compact) ────────────────────────────────────────────────────────
const P = "14px"  // standard horizontal padding

const makeBaseContainer = (dir) => ({
  position:        "fixed",
  width:           "300px",
  background:      C.bg,
  borderRadius:    "16px",
  fontFamily:      SANS,
  color:           C.text,
  overflow:        "hidden",
  boxShadow:       `0 8px 32px rgba(0,0,0,0.6), 0 0 0 1px ${C.border}`,
  WebkitFontSmoothing: "antialiased",
  direction:       dir || "ltr",
  animation:       "fadeUp 0.6s ease-out",
})

const gridTexture = {
  position:        "absolute",
  inset:           0,
  backgroundImage: `linear-gradient(${C.border}33 1px, transparent 1px), linear-gradient(90deg, ${C.border}33 1px, transparent 1px)`,
  backgroundSize:  "40px 40px",
  opacity:         0.35,
  pointerEvents:   "none",
  borderRadius:    "16px",
}

const headerRow = {
  display:         "flex",
  justifyContent:  "space-between",
  alignItems:      "center",
  padding:         `12px ${P} 0`,
  position:        "relative",
  zIndex:          1,
  cursor:          "grab",
}

const profileArea = {
  display:         "flex",
  alignItems:      "center",
  gap:             "8px",
}

const profileImg = {
  width:           "26px",
  height:          "26px",
  borderRadius:    "50%",
  border:          `1.5px solid ${C.accent20}`,
  objectFit:       "cover",
}

const profileNameStyle = {
  fontSize:        "12px",
  fontWeight:      "600",
  color:           C.text,
}

const sectionLabel = {
  fontFamily:      MONO,
  fontSize:        "8.5px",
  fontWeight:      "500",
  letterSpacing:   "0.12em",
  textTransform:   "uppercase",
  color:           C.accent,
  marginTop:       "1px",
}

const timeBadge = {
  fontFamily:      MONO,
  fontSize:        "9px",
  color:           C.muted,
}

// Hero
const heroWrap = {
  padding:         `6px ${P} 10px`,
  display:         "flex",
  justifyContent:  "space-between",
  alignItems:      "flex-end",
  position:        "relative",
  zIndex:          1,
}

const heroNum = {
  fontSize:        "50px",
  fontWeight:      "900",
  lineHeight:      "0.9",
  letterSpacing:   "-2px",
  color:           C.text,
}

const heroLabel = {
  fontFamily:      MONO,
  fontSize:        "8.5px",
  color:           C.dim,
  letterSpacing:   "0.08em",
  textTransform:   "uppercase",
  marginTop:       "3px",
}

const heroRightCol = {
  display:         "flex",
  flexDirection:   "column",
  alignItems:      "flex-end",
  gap:             "5px",
  paddingBottom:   "2px",
}

const scoreRingStyle = {
  width:           "44px",
  height:          "44px",
  position:        "relative",
}

const scoreText = {
  position:        "absolute",
  inset:           0,
  display:         "flex",
  flexDirection:   "column",
  alignItems:      "center",
  justifyContent:  "center",
}

const scoreNum = {
  fontFamily:      MONO,
  fontSize:        "13px",
  fontWeight:      "700",
  color:           C.text,
  lineHeight:      "1",
}

const scoreLbl = {
  fontFamily:      MONO,
  fontSize:        "6.5px",
  color:           C.dim,
  letterSpacing:   "0.1em",
  textTransform:   "uppercase",
  marginTop:       "1px",
}

const streakBadge = {
  fontFamily:      MONO,
  fontSize:        "9px",
  color:           C.accent,
  background:      C.accent10,
  border:          `1px solid ${C.accent20}`,
  borderRadius:    "100px",
  padding:         "2px 8px",
}

// Progress bar
const barWrap = {
  margin:          `0 ${P} 8px`,
  height:          "3px",
  background:      C.surface2,
  borderRadius:    "2px",
  overflow:        "hidden",
  position:        "relative",
  zIndex:          1,
}

const barFill = (pct, color) => ({
  height:          "100%",
  width:           `${pct}%`,
  background:      color,
  borderRadius:    "2px",
  animation:       "fillBar 1.2s ease-out",
})

// KPI grid
const kpiGrid = {
  display:         "grid",
  gridTemplateColumns: "1fr 1fr 1fr",
  gap:             "1px",
  background:      C.border,
  margin:          `0 ${P}`,
  borderRadius:    "10px",
  overflow:        "hidden",
  position:        "relative",
  zIndex:          1,
}

const kpiCell = {
  background:      C.surface,
  padding:         "8px 6px",
  display:         "flex",
  flexDirection:   "column",
  alignItems:      "center",
  gap:             "2px",
}

const kpiValue = {
  fontFamily:      MONO,
  fontSize:        "18px",
  fontWeight:      "700",
  lineHeight:      "1",
  letterSpacing:   "-0.5px",
  color:           C.text,
}

const kpiLabel = {
  fontFamily:      MONO,
  fontSize:        "8px",
  color:           C.dim,
  letterSpacing:   "0.08em",
  textTransform:   "uppercase",
}

// Category pills
const catRow = {
  display:         "flex",
  justifyContent:  "center",
  gap:             "4px",
  padding:         `8px ${P} 0`,
  position:        "relative",
  zIndex:          1,
}

const catPill = (color) => ({
  fontFamily:      SANS,
  fontSize:        "10px",
  fontWeight:      "600",
  color:           color,
  background:      `${color}15`,
  border:          `1px solid ${color}25`,
  borderRadius:    "100px",
  padding:         "2px 8px",
  display:         "inline-flex",
  alignItems:      "center",
  gap:             "3px",
})

// Maintenance panel
const WIDGET_DIR = "$HOME/Library/Application Support/Übersicht/widgets/linkedin-activity"

function togglePanel(e) {
  e.stopPropagation()
  let el = e.currentTarget
  while (el && !el.getAttribute("data-draggable")) el = el.parentElement
  if (!el) return
  const panel = el.querySelector("[data-maintenance]")
  if (!panel) return
  // Close history panel if open
  const hist = el.querySelector("[data-history]")
  if (hist) hist.style.display = "none"
  const isHidden = panel.style.display === "none"
  panel.style.display = isHidden ? "flex" : "none"
}

function toggleHistory(e) {
  e.stopPropagation()
  let el = e.currentTarget
  while (el && !el.getAttribute("data-draggable")) el = el.parentElement
  if (!el) return
  const panel = el.querySelector("[data-history]")
  if (!panel) return
  // Close maintenance panel if open
  const maint = el.querySelector("[data-maintenance]")
  if (maint) maint.style.display = "none"
  const isHidden = panel.style.display === "none"
  panel.style.display = isHidden ? "flex" : "none"
}

const panelOverlay = {
  display:         "none",
  flexDirection:   "column",
  gap:             "6px",
  padding:         `10px ${P} 12px`,
  background:      C.surface,
  borderTop:       `1px solid ${C.border}`,
  position:        "relative",
  zIndex:          3,
}

const panelTitle = {
  fontFamily:      MONO,
  fontSize:        "9px",
  letterSpacing:   "0.1em",
  textTransform:   "uppercase",
  color:           C.accent,
  marginBottom:    "2px",
}

const makePanelBtn = (dir) => ({
  display:         "flex",
  alignItems:      "center",
  gap:             "8px",
  padding:         "8px 10px",
  background:      C.surface2,
  border:          `1px solid ${C.border}`,
  borderRadius:    "8px",
  fontFamily:      SANS,
  fontSize:        "11px",
  fontWeight:      "500",
  color:           C.text,
  cursor:          "pointer",
  direction:       dir || "ltr",
})

const panelBtnIcon = {
  fontFamily:      MONO,
  fontSize:        "10px",
  color:           C.accent,
  flexShrink:      0,
}

const panelBtnSub = {
  fontFamily:      MONO,
  fontSize:        "11px",
  color:           C.text,
  marginTop:       "2px",
  opacity:         0.7,
}

// CTA button
const ctaButton = {
  display:         "flex",
  alignItems:      "center",
  justifyContent:  "center",
  gap:             "4px",
  margin:          `8px ${P} 0`,
  padding:         "7px 12px",
  background:      C.accent10,
  border:          `1px solid ${C.accent20}`,
  borderRadius:    "8px",
  fontFamily:      MONO,
  fontSize:        "10px",
  fontWeight:      "600",
  color:           C.accent,
  cursor:          "pointer",
  position:        "relative",
  zIndex:          2,
}

// Actions
const actionsWrap = {
  padding:         `8px ${P} 12px`,
  display:         "flex",
  flexDirection:   "column",
  gap:             "5px",
  position:        "relative",
  zIndex:          1,
}

const actionLine = (isGood) => ({
  display:         "flex",
  alignItems:      "center",
  gap:             "6px",
  fontSize:        "11px",
  fontFamily:      SANS,
  fontWeight:      "500",
  color:           isGood ? C.text : C.amber,
})

const actionDot = (isGood) => ({
  width:           "4px",
  height:          "4px",
  borderRadius:    "50%",
  flexShrink:      0,
  background:      isGood ? C.green : C.amber,
  boxShadow:       isGood ? `0 0 4px ${C.green}60` : `0 0 4px ${C.amber}40`,
})

// Helpers
function sColor(s) {
  if (s >= 70) return C.green
  if (s >= 40) return C.amber
  return C.red
}

function barColor(s) {
  if (s >= 70) return C.green
  if (s >= 40) return C.accent
  return C.red
}

function ScoreRingSVG({ score, color, label }) {
  const r = 18
  const circ = 2 * Math.PI * r
  const offset = circ - (score / 100) * circ
  return (
    <div style={scoreRingStyle}>
      <svg width="44" height="44" viewBox="0 0 44 44" style={{ transform: "rotate(-90deg)" }}>
        <circle cx="22" cy="22" r={r} fill="none" stroke={C.surface2} strokeWidth="3.5" />
        <circle cx="22" cy="22" r={r} fill="none" stroke={color} strokeWidth="3.5"
          strokeLinecap="round"
          strokeDasharray={circ}
          strokeDashoffset={offset}
          style={{ transition: "stroke-dashoffset 1.5s ease-out" }}
        />
      </svg>
      <div style={scoreText}>
        <span style={scoreNum}>{score}</span>
        <span style={scoreLbl}>{label || "score"}</span>
      </div>
    </div>
  )
}

// ── Render ───────────────────────────────────────────────────────────────────
export const render = ({ output }) => {
  let d = {}
  try { d = JSON.parse(output) } catch (_) {}

  const ui = d.ui || {}
  const dir = ui.direction || "ltr"
  const baseContainer = makeBaseContainer(dir)
  const panelBtn = makePanelBtn(dir)

  const saved = getSavedPos()
  const container = saved
    ? { ...baseContainer, left: saved.left, top: saved.top, right: "auto", bottom: "auto" }
    : { ...baseContainer, bottom: "24px", right: "24px" }

  if (d.error) {
    return (
      <div style={container} data-draggable>
        <style>{keyframes}</style>
        <div style={gridTexture} />
        <div style={{ padding: "20px", fontSize: "11px", fontFamily: MONO, color: C.muted, textAlign: "center", position: "relative", zIndex: 1 }}>
          {ui.no_data || "NO DATA AVAILABLE"}
        </div>
      </div>
    )
  }

  const {
    health_score      = 0,
    connections_today = 0,
    connections_week  = 0,
    connections_total = 0,
    streak            = 0,
    acceptance_rate   = 0,
    network_count     = 0,
    categories        = {},
    profile           = {},
    score_reasons     = [],
    token_expires     = "",
    token_days_left   = 999,
    network_cache_days = 999,
    post_cache_days   = 999,
    updated_at        = "--:--",
  } = d

  const sc = sColor(health_score)
  const bc = barColor(health_score)
  const actions = score_reasons.slice(0, 3)
  const hasPhoto = profile.photo && profile.photo.length > 10
  const tokenWarn = token_days_left < 14

  return (
    <div style={container} data-draggable>
      <style>{keyframes}</style>
      <div style={gridTexture} />

      {/* Header - drag handle */}
      <div style={headerRow} onMouseDown={startDrag}>
        <div style={profileArea}>
          {hasPhoto && <img src={profile.photo} style={profileImg} />}
          <div>
            <div style={profileNameStyle}>{profile.name || "LinkedIn"}</div>
            <div style={sectionLabel}>{ui.activity_label || "linkedin activity"}</div>
          </div>
        </div>
        <div style={{ display: "flex", alignItems: "center", gap: "6px" }}>
          <div style={timeBadge}>{updated_at}</div>
          <div
            data-clickable
            onClick={toggleHistory}
            style={{
              fontFamily: MONO,
              fontSize: "12px",
              color: C.muted,
              cursor: "pointer",
              padding: "2px 4px",
              lineHeight: "1",
            }}
            title={ui.run_history || "Run History"}
          >&#9776;</div>
          <div
            data-clickable
            onClick={togglePanel}
            style={{
              fontFamily: MONO,
              fontSize: "14px",
              color: C.muted,
              cursor: "pointer",
              padding: "2px 4px",
              lineHeight: "1",
            }}
          >&#9881;</div>
        </div>
      </div>

      {/* Hero */}
      <div style={heroWrap}>
        <div>
          <div style={heroNum}>{connections_week}</div>
          <div style={heroLabel}>{ui.connections_this_week || "connections this week"}</div>
        </div>
        <div style={heroRightCol}>
          <ScoreRingSVG score={health_score} color={sc} label={ui.score_label} />
          {streak >= 2 && (
            <div style={streakBadge}>{streak}{ui.streak_suffix || "d streak"}</div>
          )}
        </div>
      </div>

      {/* Progress */}
      <div style={barWrap}>
        <div style={barFill(health_score, bc)} />
      </div>

      {/* KPI Grid */}
      <div style={kpiGrid}>
        <div style={kpiCell}>
          <span style={kpiValue}>{connections_today}</span>
          <span style={kpiLabel}>{ui.today_label || "today"}</span>
        </div>
        <div style={kpiCell}>
          <span style={kpiValue}>{network_count > 0 ? network_count : connections_total}</span>
          <span style={kpiLabel}>{ui.network_label || "network"}</span>
        </div>
        <div style={kpiCell}>
          <span style={kpiValue}>{acceptance_rate}%</span>
          <span style={kpiLabel}>{ui.accept_label || "accept"}</span>
        </div>
      </div>

      {/* Categories */}
      <div style={catRow}>
        <div style={catPill(C.blue)}>
          <span>{categories.recruiters_week || 0}</span>
          <span>{ui.cat1_label || "Recruiters"}</span>
        </div>
        <div style={catPill(C.accent)}>
          <span>{categories.hiring_managers_week || 0}</span>
          <span>{ui.cat2_label || "Managers"}</span>
        </div>
        <div style={catPill("#c084fc")}>
          <span>{categories.peers_week || 0}</span>
          <span>{ui.cat3_label || "Peers"}</span>
        </div>
      </div>

      {/* Connect Button */}
      {(ui.connect_enabled !== false) && (
        <div
          style={ctaButton}
          data-clickable
          onClick={() => { run("osascript -e 'tell application \"Terminal\"' -e 'activate' -e 'do script \"claude \\\"/linkedin-networker all 25\\\"\"' -e 'end tell'") }}
        >
          {ui.connect_label || "+ Connect 25 people"}
        </div>
      )}

      {/* Actions */}
      {actions.length > 0 && (
        <div style={actionsWrap}>
          {actions.map((r, i) => {
            const isGood = r.icon === "good"
            return (
              <div key={i} style={actionLine(isGood)}>
                <div style={actionDot(isGood)} />
                <span>{r.text}</span>
              </div>
            )
          })}
        </div>
      )}

      {/* Run History Panel */}
      <div data-history style={{ ...panelOverlay, maxHeight: "260px", overflowY: "auto" }}>
        <div style={panelTitle}>{ui.run_history || "Run History"}</div>
        {(d.summaries || []).length === 0 && (
          <div style={{ fontFamily: MONO, fontSize: "11px", color: C.muted, textAlign: "center", padding: "8px 0" }}>
            {ui.no_runs || "No runs yet"}
          </div>
        )}
        {(d.summaries || []).map((s, i) => (
          <div
            key={i}
            style={{
              ...makePanelBtn(dir),
              justifyContent: "space-between",
            }}
            data-clickable
            onClick={() => run(`bash "$HOME/Library/Application Support/Übersicht/widgets/linkedin-activity/view-summary.sh" "${s.file}"`)}
          >
            <div style={{ display: "flex", flexDirection: "column", gap: "3px" }}>
              <div style={{ fontFamily: MONO, fontSize: "12px", fontWeight: "600", color: C.text }}>
                {s.date}
              </div>
              <div style={{ display: "flex", gap: "6px", alignItems: "center" }}>
                <span style={{ fontFamily: MONO, fontSize: "10px", color: C.accent }}>{s.connected} connected</span>
                <span style={{ fontFamily: MONO, fontSize: "9px", color: C.muted }}>/ {s.reviewed} reviewed</span>
              </div>
              <div style={{ display: "flex", gap: "4px", marginTop: "2px" }}>
                {s.recruiters > 0 && (
                  <span style={{ fontFamily: MONO, fontSize: "9px", color: C.blue, background: `${C.blue}15`, padding: "1px 5px", borderRadius: "100px" }}>
                    {s.recruiters}r
                  </span>
                )}
                {s.hiring_managers > 0 && (
                  <span style={{ fontFamily: MONO, fontSize: "9px", color: C.accent, background: `${C.accent}15`, padding: "1px 5px", borderRadius: "100px" }}>
                    {s.hiring_managers}hm
                  </span>
                )}
                {s.peers > 0 && (
                  <span style={{ fontFamily: MONO, fontSize: "9px", color: "#c084fc", background: "#c084fc15", padding: "1px 5px", borderRadius: "100px" }}>
                    {s.peers}p
                  </span>
                )}
              </div>
            </div>
            <span style={{ fontFamily: MONO, fontSize: "10px", color: C.accent, flexShrink: 0 }}>
              {ui.view_summary || "View"} &#8599;
            </span>
          </div>
        ))}
      </div>

      {/* Maintenance Panel */}
      <div data-maintenance style={panelOverlay}>
        <div style={panelTitle}>{ui.maintenance_title || "maintenance"}</div>

        <div
          style={panelBtn}
          data-clickable
          onClick={() => run(`bash "${WIDGET_DIR}/fetch-data.sh" > /dev/null && touch "${WIDGET_DIR}/index.jsx"`)}
        >
          <span style={panelBtnIcon}>&#8635;</span>
          <span>{ui.refresh_data || "Refresh data"}</span>
        </div>

        {(() => {
          const overdue = network_cache_days > 7
          const clr = overdue ? C.red : C.accent
          return (
            <div
              style={{ ...panelBtn, ...(overdue ? { borderColor: C.red + "50", background: C.red + "08" } : {}) }}
              data-clickable
              onClick={() => run(`osascript -e 'tell application "Terminal"' -e 'activate' -e 'do script "claude \\"Update my LinkedIn network count in the widget\\""' -e 'end tell'`)}
            >
              <span style={{ ...panelBtnIcon, color: clr }}>#</span>
              <div>
                <div>{ui.update_network || "Update network count"}</div>
                <div style={{ ...panelBtnSub, color: overdue ? C.red : undefined }}>
                  {ui.network_status || ""}
                </div>
              </div>
            </div>
          )
        })()}

        {(() => {
          const overdue = post_cache_days > 3
          const clr = overdue ? C.red : C.accent
          return (
            <div
              style={{ ...panelBtn, ...(overdue ? { borderColor: C.red + "50", background: C.red + "08" } : {}) }}
              data-clickable
              onClick={() => run(`osascript -e 'tell application "Terminal"' -e 'activate' -e 'do script "claude \\"Check my last LinkedIn post and update the widget\\""' -e 'end tell'`)}
            >
              <span style={{ ...panelBtnIcon, color: clr }}>&#9998;</span>
              <div>
                <div>{ui.update_post || "Update last post"}</div>
                <div style={{ ...panelBtnSub, color: overdue ? C.red : undefined }}>
                  {ui.post_status || ""}
                </div>
              </div>
            </div>
          )
        })()}

        {(() => {
          const overdue = token_days_left <= 0
          const warn = token_days_left < 14
          const clr = overdue ? C.red : warn ? C.amber : C.accent
          return (
            <div
              style={{ ...panelBtn, ...(overdue ? { borderColor: C.red + "50", background: C.red + "08" } : warn ? { borderColor: C.amber + "50", background: C.amber + "08" } : {}) }}
              data-clickable
              onClick={() => run(`open "https://www.linkedin.com/developers/tools/oauth/token-generator"`)}
            >
              <span style={{ ...panelBtnIcon, color: clr }}>&#9919;</span>
              <div>
                <div style={{ color: overdue ? C.red : warn ? C.amber : C.text }}>{ui.renew_token || "Renew LinkedIn token"}</div>
                <div style={{ ...panelBtnSub, color: overdue ? C.red : warn ? C.amber : undefined }}>
                  {ui.token_status || ""}
                </div>
              </div>
            </div>
          )
        })()}
      </div>

    </div>
  )
}
