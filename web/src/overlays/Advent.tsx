// Over the calendar close-up. It covers the screen and passes the mouse on: the doors are the real model underneath.
import { useEffect, useRef, useState } from 'react'
import { cn } from '@/lib/utils'
import { nui, useNuiEvent } from '@/lib/nui'
import { Kbd, clock } from '@/components/common'
import ItemImage from '@/components/ItemImage'
import { list, type AdventPrizeCard, type AdventView } from '@/lib/types'

export default function Advent({ initial }: { initial: AdventView }) {
  const [view, setView] = useState(initial)
  const [left, setLeft] = useState(initial.left)
  const [hover, setHover] = useState<{ day: number; state: string } | null>(null)
  const [hint, setHint] = useState<{ text: string; key: number } | null>(null)
  const [prize, setPrize] = useState<(AdventPrizeCard & { key: number }) | null>(null)
  const pos = useRef<{ x: number; y: number } | null>(null)
  const sent = useRef(true)

  useNuiEvent<AdventView>('adventView', (v) => { if (v) { setView(v); setLeft(v.left) } })
  useNuiEvent<{ day?: number; state?: string }>('adventHover', (d) => setHover(d?.day && d.state ? { day: d.day, state: d.state } : null))
  useNuiEvent<{ text: string }>('adventHint', (d) => { if (d?.text) setHint({ text: d.text, key: Date.now() }) })
  useNuiEvent<AdventPrizeCard>('adventPrize', (d) => { if (d) setPrize({ ...d, prizes: list(d.prizes), bonus: list(d.bonus), key: Date.now() }) })

  useEffect(() => {
    const t = window.setInterval(() => setLeft((s) => Math.max(0, s - 1)), 1000)
    const key = (e: KeyboardEvent) => { if (e.key === 'Escape' || e.key === 'Backspace') void nui('advent:close') }
    window.addEventListener('keydown', key)
    // at most one position every other frame
    let frame = 0
    let raf = 0
    const tick = () => {
      frame++
      if (frame % 2 === 0 && !sent.current && pos.current) {
        sent.current = true
        void nui('advent:cursor', pos.current)
      }
      raf = requestAnimationFrame(tick)
    }
    raf = requestAnimationFrame(tick)
    return () => { window.clearInterval(t); window.removeEventListener('keydown', key); cancelAnimationFrame(raf) }
  }, [])
  useEffect(() => {
    if (!hint) return
    const t = window.setTimeout(() => setHint(null), 2600)
    return () => window.clearTimeout(t)
  }, [hint])

  const states = list<string>(view.states)
  const ready = states.filter((s) => s === 'ready').length
  const todayReady = view.day >= 1 && view.day <= 24 && states[view.day - 1] === 'ready'
  const text = hint ? hint.text
    : hover ? hover.state === 'ready' ? `Open door ${hover.day}` : hover.state === 'locked' ? (view.day === 0 ? 'The doors open in December' : `Door ${hover.day} opens on ${hover.day} December`) : hover.state === 'missed' ? `Door ${hover.day} was missed` : `Door ${hover.day} is open`
    : todayReady ? `Door ${view.day} is ready. Find it and click it`
    : ready ? `${ready} ${ready === 1 ? 'door' : 'doors'} left to catch up on`
    : view.opened === 24 ? 'Every door is open. Merry Christmas!'
    : view.day === 0 ? 'The doors open in December' : view.day < 24 ? `Come back tomorrow` : 'All done for this year'
  const tone = hint || hover?.state === 'locked' || hover?.state === 'missed' ? 'mute' : 'on'

  return (
    <div
      className={cn('fixed inset-0 z-30', hover?.state === 'ready' ? 'cursor-pointer' : 'cursor-default')}
      onMouseMove={(e) => { pos.current = { x: e.clientX / window.innerWidth, y: e.clientY / window.innerHeight }; sent.current = false }}
      onMouseDown={(e) => {
        if (e.button === 2) { void nui('advent:close'); return }
        if (e.button !== 0) return
        // the click has to land where the cursor is now, not where it was a moment ago
        void nui('advent:cursor', { x: e.clientX / window.innerWidth, y: e.clientY / window.innerHeight }).then(() => window.setTimeout(() => void nui('advent:click'), 20))
      }}
      onContextMenu={(e) => e.preventDefault()}
    >
      <div className="fade-up pointer-events-none absolute top-8 left-8 w-[230px] rounded-lg border border-white/[0.07] bg-panel/92 px-4 py-3.5 shadow-[0_12px_40px_rgba(0,0,0,0.7)]">
        <div className="text-[10px] font-extrabold tracking-[0.16em] text-white/40 uppercase">Advent calendar</div>
        <div className="mt-1 text-[22px] leading-none font-black tracking-tight uppercase">{view.day === 0 ? 'Not yet' : `${view.day} December`}</div>
        <div className="mt-3 grid grid-cols-12 gap-[3px]">
          {states.map((s, i) => <span key={i} className={cn('h-1.5 rounded-[2px]', s === 'opened' ? 'bg-white' : s === 'ready' ? 'pulse-dot bg-warn' : 'bg-white/[0.12]')} />)}
        </div>
        <div className="mt-2.5 flex justify-between text-[11px] text-white/45">
          <span><b className="text-white">{view.opened}</b> of 24 opened</span>
          {view.day >= 1 && view.day < 24 && left > 0 && <span className="tnum">next in {clock(left)}</span>}
        </div>
      </div>

      <div className="pointer-events-none absolute inset-x-0 bottom-6 flex justify-center">
        <div className="fade-up flex items-center gap-5 rounded-lg border border-white/[0.07] bg-panel/92 px-5 py-3 shadow-[0_12px_40px_rgba(0,0,0,0.7)]">
          <span className={cn('text-[12.5px] font-black tracking-tight uppercase', tone === 'mute' ? 'text-white/55' : 'text-white')}>{text}</span>
          <span className="h-5 w-px bg-white/[0.12]" />
          {hover?.state === 'ready' && <span className="flex items-center gap-2"><Kbd className="h-6 text-[11px]">Click</Kbd><span className="text-[12px] font-extrabold tracking-[0.03em] text-white/75 uppercase">Open</span></span>}
          <span className="flex items-center gap-2"><Kbd className="h-6 text-[11px]">Esc</Kbd><span className="text-[12px] font-extrabold tracking-[0.03em] text-white/75 uppercase">Put away</span></span>
        </div>
      </div>

      {prize && <Prize key={prize.key} prize={prize} onDone={() => setPrize(null)} />}
    </div>
  )
}

function Prize({ prize, onDone }: { prize: AdventPrizeCard; onDone: () => void }) {
  const [leaving, setLeaving] = useState(false)
  const done = useRef(onDone)
  done.current = onDone
  const bonus = list<AdventPrizeCard['prizes'][number]>(prize.bonus)
  useEffect(() => {
    const ms = bonus.length ? 9000 : 6000
    const a = window.setTimeout(() => setLeaving(true), ms)
    const b = window.setTimeout(() => done.current(), ms + 350)
    return () => { window.clearTimeout(a); window.clearTimeout(b) }
  }, []) // eslint-disable-line react-hooks/exhaustive-deps
  const row = (p: AdventPrizeCard['prizes'][number], i: number) => (
    <div key={i} className="fade-up flex items-center gap-3 border-b border-white/[0.04] px-4 py-2 last:border-0" style={{ animationDelay: `${200 + i * 140}ms` }}>
      <ItemImage item={p.item} type={p.type} label={p.label} className="size-10" />
      <div className="min-w-0 flex-1">
        <div className="truncate text-[13px] font-bold">{p.label}</div>
        <div className="text-[11px] text-white/40">{p.type === 'money' ? `$${p.amount.toLocaleString('en-US')}` : p.type === 'nothing' ? 'Better luck tomorrow' : p.amount > 1 ? `x${p.amount}` : 'Yours to keep'}</div>
      </div>
    </div>
  )
  return (
    <div className={cn('pointer-events-none absolute top-[16%] right-8 w-[300px] transition-all duration-300', leaving && 'translate-x-4 opacity-0')}>
      <div className="slide-in-right overflow-hidden rounded-lg border border-white/[0.07] bg-panel/92 shadow-[0_12px_40px_rgba(0,0,0,0.7)]">
        <div className="px-4 pt-3.5 pb-3">
          <div className="text-[10px] font-extrabold tracking-[0.16em] text-white/40 uppercase">Behind the door</div>
          <div className="mt-0.5 text-[26px] leading-none font-black tracking-tight uppercase">Door {prize.day}</div>
          {prize.note && <p className="mt-2 text-[12.5px] leading-snug text-white/65">{prize.note}</p>}
        </div>
        <div className="border-t border-white/[0.06]">
          {prize.prizes.map(row)}
          {prize.prizes.length === 0 && <div className="px-4 py-3 text-[12px] text-white/45">A chocolate. Enjoy it.</div>}
        </div>
      </div>
      {bonus.length > 0 && (
        <div className="slide-in-right mt-3 overflow-hidden rounded-lg border border-warn/30 bg-panel/92 shadow-[0_12px_40px_rgba(0,0,0,0.7)]" style={{ animationDelay: '900ms' }}>
          <div className="px-4 pt-3.5 pb-3">
            <div className="text-[10px] font-extrabold tracking-[0.16em] text-warn uppercase">All 24 opened</div>
            <div className="mt-0.5 text-[20px] leading-none font-black tracking-tight uppercase">Bonus</div>
          </div>
          <div className="border-t border-white/[0.06]">{bonus.map(row)}</div>
        </div>
      )}
    </div>
  )
}
