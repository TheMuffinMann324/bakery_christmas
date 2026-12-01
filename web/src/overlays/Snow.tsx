// The wardrobe: what a snowman wears. Hovering something tries it on in the world, clicking keeps it.
import { useEffect, useState } from 'react'
import { Lightbulb, RotateCcw, RotateCw, X } from 'lucide-react'
import { cn } from '@/lib/utils'
import { isNui, nui } from '@/lib/nui'
import { list, type SnowView } from '@/lib/types'
import { Button } from '@/components/ui/button'

type Res = { ok: boolean; error?: string; worn?: Record<string, string> }

// Lua sends an empty table as a list
const wornOf = (v: unknown): Record<string, string> => (v && typeof v === 'object' && !Array.isArray(v) ? (v as Record<string, string>) : {})

export default function Wardrobe({ initial }: { initial: SnowView }) {
  const slots = list<SnowView['slots'][number]>(initial.slots).map((s) => ({ ...s, props: list<typeof s.props[number]>(s.props) })).filter((s) => s.props.length > 0)
  const [worn, setWorn] = useState(() => wornOf(initial.worn))
  const [open, setOpen] = useState(slots[0]?.id ?? '')
  const [busy, setBusy] = useState(false)
  const [show, setShow] = useState<'all' | 'lit' | 'unlit'>('all')
  const [error, setError] = useState('')
  const slot = slots.find((s) => s.id === open)
  const shown = slot?.props.filter((p) => show === 'all' || (show === 'lit') === !!p.lit) ?? []

  useEffect(() => {
    const key = (e: KeyboardEvent) => { if (e.key === 'Escape' || e.key === 'Backspace') void nui('snow:close') }
    window.addEventListener('keydown', key)
    return () => window.removeEventListener('keydown', key)
  }, [])
  useEffect(() => {
    if (!error) return
    const t = window.setTimeout(() => setError(''), 3200)
    return () => window.clearTimeout(t)
  }, [error])

  const preview = (prop?: string) => void nui('snow:preview', { id: initial.id, slot: prop === undefined ? undefined : open, prop })
  const turn = (by: number) => void nui('snow:turn', { id: initial.id, by })
  const wear = async (prop: string) => {
    if (busy) return
    setBusy(true)
    const res = isNui ? await nui<Res>('snow:wear', { id: initial.id, slot: open, prop }) : { ok: true, worn: { ...worn, [open]: prop } }
    setBusy(false)
    if (res.ok) setWorn(wornOf(res.worn))
    else setError(res.error || "That didn't work.")
  }

  return (
    <div className="fixed inset-y-0 left-0 z-30 flex w-[440px] max-w-full items-center p-5">
      <div className="fade-up grain relative flex max-h-full w-full flex-col overflow-hidden rounded-xl border border-white/[0.09] bg-panel shadow-[0_24px_64px_rgba(0,0,0,0.85)]">
        <header className="flex items-center justify-between gap-4 px-5 pt-4 pb-3">
          <div>
            <p className="text-[10px] leading-tight font-extrabold tracking-[0.17em] text-white/50 uppercase">Snowman</p>
            <h1 className="mt-1 text-[20px] leading-none font-black tracking-tight text-white uppercase">Dress up</h1>
          </div>
          <div className="flex gap-1">
            <Button variant="ghost" size="icon" className="size-9 text-white/55 hover:text-white" aria-label="Turn left" onClick={() => turn(-30)}><RotateCcw /></Button>
            <Button variant="ghost" size="icon" className="size-9 text-white/55 hover:text-white" aria-label="Turn right" onClick={() => turn(30)}><RotateCw /></Button>
            <Button variant="ghost" size="icon" className="size-9 text-white/55 hover:text-white" aria-label="Close" onClick={() => nui('snow:close')}><X /></Button>
          </div>
        </header>
        <div role="tablist" aria-label="What to change" className="flex flex-wrap gap-1 px-5 pb-3">
          {slots.map((s) => (
            <button key={s.id} type="button" role="tab" aria-selected={s.id === open} onClick={() => setOpen(s.id)}
              className={cn('rounded-md px-2.5 py-1.5 text-[11px] font-extrabold tracking-[0.04em] uppercase transition-colors focus-visible:ring-2 focus-visible:ring-white/65 focus-visible:outline-none',
                s.id === open ? 'bg-white text-ink' : worn[s.id] ? 'bg-white/[0.09] text-white' : 'text-white/45 hover:bg-white/[0.06] hover:text-white')}>
              {s.label}
            </button>
          ))}
        </div>
        <div className="mx-5 mb-3 flex items-center gap-1 border-t border-white/[0.06] pt-3" role="group" aria-label="Show">
          {(['all', 'lit', 'unlit'] as const).map((f) => (
            <button key={f} type="button" aria-pressed={show === f} onClick={() => setShow(f)}
              className={cn('flex items-center gap-1.5 rounded-md px-2.5 py-1 text-[11px] font-bold transition-colors focus-visible:ring-2 focus-visible:ring-white/65 focus-visible:outline-none', show === f ? 'bg-white/[0.12] text-white' : 'text-white/45 hover:text-white')}>
              {f === 'lit' && <Lightbulb className="size-3.5" aria-hidden="true" />}{f === 'all' ? 'Everything' : f === 'lit' ? 'Lights up' : 'No lights'}
            </button>
          ))}
          <span className="tnum ml-auto text-[11px] text-white/40">{shown.length}</span>
        </div>
        <div className="grid min-h-0 grid-cols-4 content-start gap-2 overflow-y-auto px-5 pb-5" onMouseLeave={() => preview()}>
          {shown.length === 0 && <p className="col-span-4 py-8 text-center text-[12px] text-white/45">Nothing like that here.</p>}
          {slot && shown.map((p) => {
            const on = worn[slot.id] === p.id
            return (
              <button key={p.id} type="button" aria-pressed={on} disabled={busy} title={p.item ? `Uses up: ${p.item}` : p.label}
                onMouseEnter={() => preview(p.id)} onClick={() => wear(on ? '' : p.id)}
                className={cn('flex flex-col items-center rounded-lg border p-1.5 transition-colors focus-visible:ring-2 focus-visible:ring-white/65 focus-visible:outline-none',
                  on ? 'border-white bg-white/[0.12]' : 'border-white/[0.06] bg-white/[0.03] hover:bg-white/[0.08]')}>
                {/* pale, because a lot of this is coal */}
                <span className={cn('relative grid aspect-square w-full place-items-center rounded-md', p.lit ? 'bg-[#2b3442]' : 'bg-[#b9c4d2]')}>
                  {p.lit && <Lightbulb className="absolute top-1 right-1 size-3.5 text-warn" aria-label="Lights up" />}
                  <img src={`props/snow/${slot.id}_${p.id}.webp`} alt="" className="size-[86%] object-contain" />
                </span>
                <span className="mt-1.5 w-full truncate text-center text-[10.5px] font-bold text-white/85">{p.label}</span>
                {p.item && <span className="w-full truncate text-center text-[9.5px] text-white/40">Uses an item</span>}
              </button>
            )
          })}
        </div>
        {error && <div className="fade-up absolute inset-x-0 bottom-4 mx-auto w-fit rounded-md bg-bad px-4 py-2 text-[12px] font-bold text-white shadow-lg">{error}</div>}
      </div>
    </div>
  )
}
