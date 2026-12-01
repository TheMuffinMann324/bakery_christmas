import { useEffect, useState } from 'react'
import { isNui, useNuiEvent } from '@/lib/nui'
import { cn } from '@/lib/utils'
import { play, preload, strain } from '@/lib/audio'
import type { BarState, ResultState, TugState } from '@/lib/types'
import Panel from '@/admin/Panel'
import { Bar, Result, Tug } from '@/overlays/Overlays'

export default function App() {
  const [admin, setAdmin] = useState(false)
  const [bar, setBar] = useState<BarState | null>(null)
  const [tug, setTug] = useState<TugState | null>(null)
  const [tap, setTap] = useState(0)
  const [result, setResult] = useState<(ResultState & { key: number }) | null>(null)

  useEffect(() => { preload() }, [])
  useNuiEvent<{ open: boolean }>('admin', (d) => setAdmin(!!d?.open))
  useNuiEvent<BarState | undefined>('bar', (d) => setBar(d ?? null))
  useNuiEvent<TugState | undefined>('tug', (d) => { setTug(d ?? null); setTap(0) })
  useNuiEvent<{ tension: number; pos: number }>('tugUpdate', (d) => setTug((t) => (t ? { ...t, ...d } : t)))
  useNuiEvent('tap', () => { setTap((n) => n + 1); void play('tick', 0.12) })
  useNuiEvent<ResultState>('result', (d) => { if (d) setResult({ ...d, key: Date.now() }) })
  useNuiEvent<{ name: string; volume: number; pan: number }>('sound', (d) => { if (d) void play(d.name, d.volume, d.pan) })
  useNuiEvent<{ id: number; volume: number; rate?: number }>('strain', (d) => { if (d) void strain(d.id, d.volume, d.rate) })

  return (
    <div className={isNui ? '' : 'min-h-full bg-[radial-gradient(ellipse_at_30%_20%,#3a3d44,#0b0c0f_70%)]'}>
      {bar && !admin && <Bar state={bar} />}
      {tug && <Tug state={tug} tap={tap} />}
      {result && <Result key={result.key} state={result} onDone={() => setResult(null)} />}
      {admin && <Panel />}
      {!isNui && <DevBar set={{ setAdmin, setBar, setTug, setResult }} />}
    </div>
  )
}

// Browser only: switch between screens while working on the UI (npm run dev).
function DevBar({ set }: { set: Record<string, (v: any) => void> }) {
  const [cur, setCur] = useState('')
  const show = (name: string) => {
    setCur(name)
    set.setAdmin(name === 'admin')
    set.setBar(name === 'bar' ? { title: 'Good spot', keys: [['E', 'Put it here'], ['Scroll', 'Turn'], ['X', 'Back']], level: 'ok' }
      : name === 'tug' ? { title: 'Pull!', keys: [['E', 'Tap to pull'], ['X', 'Let go']], level: 'ok' } : null)
    set.setTug(name === 'tug' ? { names: { a: 'Jamie', b: 'Alex' }, me: 'b', mode: 'tug', tension: 0.62, pos: 0.4 } : null)
    set.setResult(name === 'result' || name === 'lose' ? {
      key: Date.now(), won: name === 'result', other: 'Alex', winner: name === 'result' ? 'Jamie' : 'Alex', design: 'gold', jackpot: name === 'result', crown: 'purple',
      prizes: [{ type: 'item', label: 'Ruby ring', amount: 1, to: 'winner', prop: 'ring', jackpot: true }, { type: 'money', label: 'Cash envelope', amount: 640, to: 'winner', prop: 'gift', jackpot: false }],
      joke: { q: 'What do you get if you cross Santa with a duck?', a: 'A Christmas quacker.' },
    } : null)
  }
  return (
    <div className="fixed top-2 left-2 z-[100] flex gap-1 rounded-md bg-black/70 p-1">
      {['admin', 'bar', 'tug', 'result', 'lose'].map((n) => (
        <button key={n} onClick={() => show(n)} className={cn('rounded px-2 py-1 text-[10px] font-bold uppercase', cur === n ? 'bg-white text-black' : 'text-white/60')}>{n}</button>
      ))}
    </div>
  )
}
