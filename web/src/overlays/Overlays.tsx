import { useEffect, useRef, useState } from 'react'
import { cn } from '@/lib/utils'
import { Kbd } from '@/components/common'
import ItemImage from '@/components/ItemImage'
import { play } from '@/lib/audio'
import { list, type BarState, type ResultState, type TugState } from '@/lib/types'

/** The keys that matter right now, along the bottom (same bar as bakery_saferobbery's placement). */
export function Bar({ state }: { state: BarState }) {
  const keys = list<[string, string]>(state.keys)
  return (
    <div className="pointer-events-none fixed inset-x-0 bottom-6 z-30 flex justify-center">
      <div className="fade-up rounded-lg border border-white/[0.07] bg-panel/92 shadow-[0_12px_40px_rgba(0,0,0,0.7)]">
        <div className="flex items-center gap-5 px-5 py-3">
          <span className={cn('text-[12.5px] font-black tracking-tight uppercase', state.level === 'bad' ? 'text-bad' : 'text-white')}>{state.title}</span>
          {keys.length > 0 && <span className="h-5 w-px bg-white/[0.12]" />}
          {keys.map(([k, label]) => (
            <span key={k + label} className="flex items-center gap-2 whitespace-nowrap">
              <Kbd className="h-6 min-w-6 text-[11px]">{k}</Kbd>
              <span className="text-[12px] font-extrabold tracking-[0.03em] text-white/75 uppercase">{label}</span>
            </span>
          ))}
        </div>
      </div>
    </div>
  )
}

/** The tug of war: my end on the left, theirs on the right, the marker moves towards whoever is winning. */
export function Tug({ state, tap }: { state: TugState; tap: number }) {
  const mine = state.me === 'a' ? state.names.a : state.names.b
  const theirs = state.me === 'a' ? state.names.b : state.names.a
  const lead = state.me === 'a' ? -state.pos : state.pos // +1 = I'm winning
  const tension = Math.max(0, Math.min(1, state.tension))
  return (
    <div className="pointer-events-none fixed inset-x-0 bottom-[92px] z-30 flex justify-center">
      <div className="fade-up w-[420px] rounded-lg border border-white/[0.07] bg-panel/92 px-5 py-3.5 shadow-[0_12px_40px_rgba(0,0,0,0.7)]">
        <div className="flex justify-between text-[11px] font-extrabold tracking-[0.08em] text-white uppercase">
          <span className="max-w-[180px] truncate">{mine}</span>
          <span className="max-w-[180px] truncate text-white/50">{theirs}</span>
        </div>
        {state.mode === 'tug' && (
          <div className="relative mt-2.5 h-2 rounded-full bg-white/[0.08]">
            <div className="absolute inset-y-0 rounded-full bg-white transition-all duration-150 ease-linear" style={{ left: `${Math.min(50, 50 - lead * 50)}%`, right: `${Math.min(50, 50 + lead * 50)}%` }} />
            <div className="absolute top-1/2 h-4 w-px -translate-y-1/2 bg-white/30" style={{ left: '50%' }} />
            <div className="absolute top-1/2 transition-[left] duration-150 ease-linear" style={{ left: `${50 - lead * 50}%` }}>
              <div key={tap} className={cn('size-4 -translate-x-1/2 -translate-y-1/2 rounded-full border-[3px] border-panel bg-white', tap > 0 && 'tap-pop')} />
            </div>
          </div>
        )}
        <div className="mt-3 flex items-center gap-3">
          <span className="text-[9.5px] font-extrabold tracking-[0.14em] text-white/35 uppercase">Tension</span>
          <div className="h-1 flex-1 overflow-hidden rounded-full bg-white/[0.08]">
            <div className={cn('h-full rounded-full transition-all duration-150 ease-linear', tension > 0.8 ? 'bg-bad' : tension > 0.5 ? 'bg-warn' : 'bg-white/60')} style={{ width: `${tension * 100}%` }} />
          </div>
        </div>
      </div>
    </div>
  )
}

const CROWN: Record<string, string> = { red: 'Red', green: 'Green', blue: 'Blue', purple: 'Purple', orange: 'Orange', yellow: 'Yellow' }

/** What came out, and the slip of paper with the joke. The punchline turns up a little later. */
export function Result({ state, onDone }: { state: ResultState; onDone: () => void }) {
  const [punch, setPunch] = useState(false)
  const [leaving, setLeaving] = useState(false)
  const done = useRef(onDone)
  done.current = onDone
  const joke = state.joke && state.joke.q ? state.joke : null

  useEffect(() => {
    const timers = [
      window.setTimeout(() => {
        if (!joke) return
        setPunch(true)
        void play('punchline', 0.35)
      }, 3400),
      window.setTimeout(() => setLeaving(true), joke ? 8200 : 5200),
      window.setTimeout(() => done.current(), joke ? 8600 : 5600),
    ]
    if (joke) void play('joke', 0.3)
    return () => timers.forEach((t) => window.clearTimeout(t))
  }, []) // eslint-disable-line react-hooks/exhaustive-deps

  const rows: { item?: string; type: string; title: string; sub: string; jackpot?: boolean }[] = []
  for (const p of list<ResultState['prizes'][number]>(state.prizes)) {
    if (p.to !== 'both' && (p.to === 'winner') !== state.won) continue
    rows.push({
      item: p.item,
      type: p.type,
      title: p.label,
      sub: p.type === 'nothing' ? 'Better luck next time' : p.type === 'money' ? `$${p.amount.toLocaleString('en-US')}` : p.jackpot ? 'Jackpot' : p.amount > 1 ? `x${p.amount}` : 'Yours to keep',
      jackpot: p.jackpot,
    })
  }
  if (state.crown) rows.push({ item: state.crownItem || 'paper_crown', type: 'item', title: 'Paper crown', sub: CROWN[state.crown] ?? '' })

  return (
    <div className={cn('pointer-events-none fixed top-[16%] right-8 z-30 w-[300px] transition-all duration-300', leaving && 'translate-x-4 opacity-0')}>
      <div className="slide-in-right overflow-hidden rounded-lg border border-white/[0.07] bg-panel/92 shadow-[0_12px_40px_rgba(0,0,0,0.7)]">
        <div className="flex items-center gap-3 px-4 pt-3.5 pb-3">
          <ItemImage item={state.item} label="Cracker" className="size-11" />
          <div className="min-w-0">
            <div className="text-[10px] font-extrabold tracking-[0.16em] text-white/40 uppercase">{state.test ? 'Test pull' : `With ${state.other}`}</div>
            <div className="mt-0.5 truncate text-[19px] leading-tight font-black tracking-tight uppercase">
              {state.jackpot && state.won ? 'Jackpot!' : state.won ? 'You won' : `${state.winner} won`}
            </div>
          </div>
        </div>
        <div className="border-t border-white/[0.06]">
          {rows.map((r, i) => (
            <div key={i} className="fade-up flex items-center gap-3 border-b border-white/[0.04] px-4 py-2 last:border-0" style={{ animationDelay: `${180 + i * 140}ms` }}>
              <ItemImage item={r.item} type={r.type} label={r.title} className="size-10" />
              <div className="min-w-0 flex-1">
                <div className="truncate text-[13px] font-bold">{r.title}</div>
                <div className={cn('text-[11px]', r.jackpot ? 'font-bold text-warn' : 'text-white/40')}>{r.sub}</div>
              </div>
            </div>
          ))}
          {rows.length === 0 && <div className="px-4 py-3 text-[12px] text-white/45">{state.won ? 'Just the bang this time.' : 'You got the small half.'}</div>}
        </div>
      </div>

      {joke && (
        <div className="slip mt-3 px-5 pt-4 pb-5">
          <p className="text-[14px] leading-snug font-semibold">{joke.q}</p>
          <p className={cn('mt-2 min-h-[20px] text-[15px] leading-snug font-black transition-all duration-300', punch ? 'opacity-100' : 'translate-y-1 opacity-0')}>{joke.a}</p>
        </div>
      )}
    </div>
  )
}
