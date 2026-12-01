// The tree's leaderboard, chalked on the board prop. client/tree.lua renders this page in a DUI (1024 x 1024) and
// swaps it in for the board's screen texture, then sends { action: 'board', data } whenever the tree changes.
import { StrictMode, useEffect, useState } from 'react'
import { createRoot } from 'react-dom/client'
import './board.css'

interface Data {
  total: number; stage: number; ended: boolean
  goals: { label: string; points: number }[]
  top: { n: string; p: number }[]
}

const list = <T,>(v: unknown): T[] => (Array.isArray(v) ? (v as T[]) : [])
const fmt = (n: number) => Math.round(n).toLocaleString('en-GB')

// For working on it in a browser.
const SAMPLE: Data = {
  total: 18450, stage: 2, ended: false,
  goals: [{ label: 'The lights', points: 5000 }, { label: 'The tinsel', points: 15000 }, { label: 'The presents', points: 30000 }, { label: 'The star', points: 50000 }],
  top: [{ n: 'Holly Berry', p: 4200 }, { n: 'Nick Frost', p: 3650 }, { n: 'Ivy Green', p: 2100 }, { n: 'Robin Wren', p: 1800 }, { n: 'Carol Singer', p: 950 }],
}

function Board() {
  const [d, setD] = useState<Data | null>(location.protocol === 'http:' ? SAMPLE : null)     // in game it's nui://, never the sample
  useEffect(() => {
    const on = (e: MessageEvent) => {
      const m = e.data
      if (m?.action === 'board' && m.data) setD({ ...m.data, goals: list(m.data.goals), top: list(m.data.top) })
    }
    window.addEventListener('message', on)
    return () => window.removeEventListener('message', on)
  }, [])
  if (!d) return <div className="slate"><h1>Christmas Tree</h1></div>
  const next = d.goals[d.stage]
  const prev = d.stage > 0 ? d.goals[d.stage - 1].points : 0
  const part = next ? Math.min(1, Math.max(0, (d.total - prev) / Math.max(1, next.points - prev))) : 1
  // the goals and the givers share the board: fewer givers when there are lots of goals
  const rows = d.top.slice(0, Math.max(3, Math.min(5, 9 - d.goals.length)))
  return (
    <div className="slate">
      <h1>Christmas Tree</h1>
      <p className="total"><b>{fmt(d.total)}</b> points given</p>
      <ul className={d.goals.length > 5 ? 'goals many' : 'goals'}>
        {d.goals.map((g, i) => {
          const fill = i < d.stage ? 1 : i === d.stage ? part : 0
          return (
            <li key={i} className={i < d.stage ? 'done' : ''}>
              <span className="tick">{i < d.stage ? '✓' : '○'}</span>
              <span className="name">{g.label}</span>
              <span className="bar"><span style={{ width: `${fill * 100}%` }} /></span>
              <span className="pts">{fmt(g.points)}</span>
            </li>
          )
        })}
      </ul>
      <h2>{d.ended ? 'Thank you, everyone!' : 'Top givers'}</h2>
      <ol className="top">
        {rows.length === 0 && <li className="empty">Be the first to give!</li>}
        {rows.map((r, i) => (
          <li key={i}><span className="rank">{i + 1}.</span><span className="who">{r.n}</span><span className="dots" /><span className="pts">{fmt(r.p)}</span></li>
        ))}
      </ol>
    </div>
  )
}

createRoot(document.getElementById('board')!).render(<StrictMode><Board /></StrictMode>)
