// The giving window at the community tree: how far it's got and what you have that it takes. Rewards are collected
// with the tree's own target option, not here.
import { useEffect, useState } from 'react'
import { Gift, Minus, Plus, Star, TreePine, X } from 'lucide-react'
import { cn } from '@/lib/utils'
import { isNui, nui } from '@/lib/nui'
import { list, type TreeView } from '@/lib/types'
import { Button } from '@/components/ui/button'
import ItemImage from '@/components/ItemImage'

const fmt = (n: number) => Math.round(n).toLocaleString('en-GB')

type Res = { ok: boolean; error?: string; points?: number; view?: TreeView }

export function treeView(v: TreeView): TreeView {
  return { ...v, goals: list(v.goals), donations: list(v.donations) }
}

export default function TreeGive({ initial }: { initial: TreeView }) {
  const [view, setView] = useState(() => treeView(initial))
  const [units, setUnits] = useState<Record<string, number>>({})
  const [busy, setBusy] = useState(false)
  const [note, setNote] = useState<{ text: string; bad?: boolean; key: number } | null>(null)

  useEffect(() => setView(treeView(initial)), [initial])
  useEffect(() => {
    const key = (e: KeyboardEvent) => { if (e.key === 'Escape' || e.key === 'Backspace') void nui('tree:close') }
    window.addEventListener('keydown', key)
    return () => window.removeEventListener('keydown', key)
  }, [])
  useEffect(() => {
    if (!note) return
    const t = window.setTimeout(() => setNote(null), 3200)
    return () => window.clearTimeout(t)
  }, [note])

  const after = (res: Res, good: string) => {
    if (res.view) setView(treeView(res.view))
    setNote(res.ok ? { text: good, key: Date.now() } : { text: res.error || 'That didn\'t work.', bad: true, key: Date.now() })
  }
  const give = async (id: string, n: number) => {
    if (busy) return
    setBusy(true)
    const res = isNui ? await nui<Res>('tree:donate', { id, units: n }) : { ok: true, points: n * 40 }
    setBusy(false)
    after(res, `Thank you! +${fmt(res.points ?? 0)} points for the tree.`)
  }
  const { goals, stage, total, mine } = view
  const next = goals[stage]
  const prev = stage > 0 ? goals[stage - 1].points : 0
  const part = next ? Math.min(1, Math.max(0, (total - prev) / Math.max(1, next.points - prev))) : 1
  const left = mine.cap > 0 ? Math.max(0, mine.cap - mine.today) : Infinity

  return (
    <div className="fixed inset-0 z-30 flex items-center justify-center bg-black/35 p-4">
      <div className="fade-up grain relative w-full max-w-[560px] overflow-hidden rounded-xl border border-white/[0.09] bg-panel shadow-[0_24px_64px_rgba(0,0,0,0.85)]">
        <header className="flex items-center justify-between gap-4 px-5 pt-4 pb-3">
          <div className="flex items-center gap-3">
            <span className="flex size-10 items-center justify-center rounded-md bg-white/[0.06] text-white/70"><TreePine className="size-5" /></span>
            <div>
              <p className="text-[10px] leading-tight font-extrabold tracking-[0.17em] text-white/50 uppercase">Community</p>
              <h1 className="mt-1 text-[20px] leading-none font-black tracking-tight text-white uppercase">Christmas tree</h1>
            </div>
          </div>
          <Button variant="ghost" size="icon" className="size-9 text-white/55 hover:text-white" aria-label="Close" onClick={() => nui('tree:close')}><X /></Button>
        </header>

        <section className="mx-5 mb-4 rounded-lg border border-white/[0.06] bg-panel-2 p-4">
          <div className="mb-3 flex items-baseline justify-between gap-3">
            <span className="tnum text-[26px] leading-none font-black">{fmt(total)} <span className="text-[12px] font-bold text-white/45">points</span></span>
            <span className="text-[12px] text-white/60">{view.ended ? 'The tree is finished. Thank you!' : next ? `${fmt(next.points - total)} to go for ${next.label.toLowerCase()}` : ''}</span>
          </div>
          <div className="flex gap-1.5">
            {goals.map((g, i) => {
              const fill = i < stage ? 1 : i === stage ? part : 0
              return (
                <div key={i} className="min-w-0 flex-1">
                  <div className="h-2 overflow-hidden rounded-full bg-white/[0.07]"><div className="h-full rounded-full bg-white transition-[width] duration-700" style={{ width: `${fill * 100}%` }} /></div>
                  <div className={cn('mt-2 flex items-center gap-1 truncate text-[11px] font-bold', i < stage ? 'text-white' : 'text-white/40')}>{i < stage && <Star className="size-3 shrink-0" />}{g.label}</div>
                  <div className="tnum text-[10.5px] text-white/35">{fmt(g.points)}</div>
                </div>
              )
            })}
          </div>
        </section>

        <section className="px-5 pb-5">
          <div className="divide-y divide-white/[0.04] overflow-hidden rounded-lg border border-white/[0.06] bg-white/[0.025]">
            {view.donations.length === 0 && <p className="px-4 py-8 text-center text-[12.5px] text-white/45">You don't have anything the tree takes right now.</p>}
            {view.donations.map((d) => {
              const most = Math.max(1, Math.min(d.max, Number.isFinite(left) ? Math.floor(left / d.points) : d.max))
              const n = Math.min(units[d.id] ?? 1, most)
              const set = (v: number) => setUnits((u) => ({ ...u, [d.id]: Math.max(1, Math.min(most, v)) }))
              const amount = n * d.unit
              return (
                <div key={d.id} className="flex items-center gap-3 px-3 py-2.5">
                  <ItemImage item={d.item ?? 'cash'} type={d.type} label={d.label} className="size-10 shrink-0" />
                  <div className="min-w-0 flex-1">
                    <div className="truncate text-[13.5px] font-bold">{d.label}</div>
                    <div className="truncate text-[11.5px] text-white/45">{d.type === 'money' ? `$${fmt(amount)}` : `${fmt(amount)} ${amount === 1 ? 'item' : 'items'}`} · {fmt(n * d.points)} points</div>
                  </div>
                  <div className="flex items-center gap-1">
                    <Button size="icon-sm" variant="ghost" aria-label="Less" disabled={n <= 1} onClick={() => set(n - 1)}><Minus /></Button>
                    <span className="tnum w-7 text-center text-[13px] font-bold">{n}</span>
                    <Button size="icon-sm" variant="ghost" aria-label="More" disabled={n >= most} onClick={() => set(n + 1)}><Plus /></Button>
                  </div>
                  <Button size="sm" disabled={busy || view.ended || left < d.points} onClick={() => give(d.id, n)}><Gift /> Give</Button>
                </div>
              )
            })}
          </div>
          {mine.cap > 0 && <p className="mt-2 text-[11px] text-white/40">You can give {fmt(left)} more points today.</p>}
        </section>

        {note && (
          <div key={note.key} className={cn('fade-up absolute inset-x-0 bottom-4 mx-auto w-fit rounded-md px-4 py-2 text-[12px] font-bold shadow-lg', note.bad ? 'bg-bad text-white' : 'bg-white text-ink')}>{note.text}</div>
        )}
      </div>
    </div>
  )
}
