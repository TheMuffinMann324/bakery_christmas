import { useEffect, useState } from 'react'
import { emit, isNui, useNuiEvent } from '@/lib/nui'
import { cn } from '@/lib/utils'
import { play, preload, strain } from '@/lib/audio'
import type { AdventView, BarState, ResultState, SnowView, TreeView, TugState } from '@/lib/types'
import { snowView, treeView } from '@/lib/mock'
import Panel from '@/admin/Panel'
import Advent from '@/overlays/Advent'
import Wardrobe from '@/overlays/Snow'
import TreeGive from '@/overlays/Tree'
import { Bar, Result, Tug } from '@/overlays/Overlays'

export default function App() {
  const [admin, setAdmin] = useState(false)
  const [hidden, setHidden] = useState(false)
  const [bar, setBar] = useState<BarState | null>(null)
  const [tug, setTug] = useState<TugState | null>(null)
  const [tap, setTap] = useState(0)
  const [advent, setAdvent] = useState<AdventView | null>(null)
  const [snow, setSnow] = useState<SnowView | null>(null)
  const [tree, setTree] = useState<TreeView | null>(null)
  const [result, setResult] = useState<(ResultState & { key: number }) | null>(null)

  useEffect(() => { preload() }, [])
  useNuiEvent<{ open: boolean }>('admin', (d) => { setAdmin(!!d?.open); setHidden(false) })
  useNuiEvent<{ hidden: boolean }>('adminHide', (d) => setHidden(!!d?.hidden))
  useNuiEvent<AdventView | undefined>('advent', (d) => setAdvent(d ?? null))
  useNuiEvent<TreeView | undefined>('tree', (d) => setTree(d ?? null))
  useNuiEvent<SnowView | undefined>('snow', (d) => setSnow(d ?? null))
  useNuiEvent<BarState | undefined>('bar', (d) => setBar(d ?? null))
  useNuiEvent<TugState | undefined>('tug', (d) => { setTug(d ?? null); setTap(0) })
  useNuiEvent<{ tension: number; pos: number }>('tugUpdate', (d) => setTug((t) => (t ? { ...t, ...d } : t)))
  useNuiEvent('tap', () => { setTap((n) => n + 1); void play('tick', 0.12) })
  useNuiEvent<ResultState>('result', (d) => { if (d) setResult({ ...d, key: Date.now() }) })
  useNuiEvent<{ name: string; volume: number; pan: number }>('sound', (d) => { if (d) void play(d.name, d.volume, d.pan) })
  useNuiEvent<{ id: number; volume: number; rate?: number }>('strain', (d) => { if (d) void strain(d.id, d.volume, d.rate) })

  return (
    <div className={isNui ? '' : 'min-h-full bg-[radial-gradient(ellipse_at_30%_20%,#3a3d44,#0b0c0f_70%)]'}>
      {advent && <Advent initial={advent} />}
      {tree && !admin && <TreeGive initial={tree} />}
      {snow && !admin && <Wardrobe key={snow.id} initial={snow} />}
      {bar && (!admin || hidden) && !advent && <Bar state={bar} />}
      {tug && <Tug state={tug} tap={tap} />}
      {result && <Result key={result.key} state={result} onDone={() => setResult(null)} />}
      {admin && <div className={hidden ? 'hidden' : undefined}><Panel /></div>}
      {!isNui && <DevBar set={{ setAdmin, setBar, setTug, setResult, setAdvent, setTree, setSnow }} />}
    </div>
  )
}

// Browser only: switch between screens while working on the UI (npm run dev).
function DevBar({ set }: { set: Record<string, (v: any) => void> }) {
  const [cur, setCur] = useState('')
  const show = (name: string) => {
    setCur(name)
    set.setAdmin(name === 'admin')
    set.setTree(name === 'tree' ? treeView : null)
    set.setSnow(name === 'snow' ? snowView() : null)
    set.setAdvent(name === 'advent' ? { day: 8, left: 18730, opened: 6, bonus: false, states: Array.from({ length: 24 }, (_, i) => (i < 6 ? 'opened' : i < 8 ? 'ready' : 'locked')) } : null)
    if (name === 'advent') window.setTimeout(() => { emit('adventHover', { day: 8, state: 'ready' }); emit('adventPrize', { day: 7, note: 'Nearly halfway!', prizes: [{ type: 'money', item: 'cash', label: 'Pocket money', amount: 140 }, { type: 'item', item: 'cracker_yoyo', label: 'Yo-yo', amount: 1 }], bonus: [{ type: 'item', item: 'cracker_ring', label: 'Ruby ring', amount: 1 }] }) }, 300)
    set.setBar(name === 'bar' ? { title: 'Good spot', keys: [['E', 'Put it here'], ['Scroll', 'Turn'], ['X', 'Back']], level: 'ok' }
      : name === 'tug' ? { title: 'Pull!', keys: [['E', 'Tap to pull']], level: 'ok' } : null)
    set.setTug(name === 'tug' ? { names: { a: 'Jamie', b: 'Alex' }, me: 'b', mode: 'tug', tension: 0.62, pos: 0.4 } : null)
    set.setResult(name === 'result' || name === 'lose' ? {
      key: Date.now(), won: name === 'result', other: 'Alex', winner: name === 'result' ? 'Jamie' : 'Alex', item: 'cracker_gold', crownItem: 'paper_crown', jackpot: name === 'result', crown: 'purple',
      prizes: [{ type: 'item', item: 'cracker_ring', label: 'Ruby ring', amount: 1, to: 'winner', prop: 'ring', jackpot: true }, { type: 'money', item: 'cash', label: 'Cash envelope', amount: 640, to: 'winner', prop: 'gift', jackpot: false }],
      joke: { q: 'What do you get if you cross Santa with a duck?', a: 'A Christmas quacker.' },
    } : null)
  }
  return (
    <div className="fixed top-2 left-2 z-[100] flex gap-1 rounded-md bg-black/70 p-1">
      {['admin', 'advent', 'tree', 'snow', 'bar', 'tug', 'result', 'lose'].map((n) => (
        <button key={n} onClick={() => show(n)} className={cn('rounded px-2 py-1 text-[10px] font-bold uppercase', cur === n ? 'bg-white text-black' : 'text-white/60')}>{n}</button>
      ))}
    </div>
  )
}
